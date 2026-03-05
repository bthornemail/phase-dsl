module Snapshot.Canonical.JSON
  ( parseSnapshotJSON
  , renderSnapshotJSON
  ) where

import Data.Aeson (Value(..), eitherDecodeStrict', encode, object, (.=))
import Data.Aeson.Types (Parser, parseEither, withObject)
import Data.ByteString (ByteString)
import Data.Int (Int32)
import Data.List (sort)
import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import qualified Data.Aeson.Key as K
import qualified Data.Aeson.KeyMap as KM
import qualified Data.Vector as V
import Snapshot.Canonical.Math (Q16_16(..), Q8_24(..), Q2_30(..), parseDecInt32)
import Snapshot.Canonical.Model
  ( EntityId
  , Oscillator
  , Snapshot
  , entityIdValue
  , maxEntities
  , mkEntityId
  , mkOscillator
  , mkSnapshot
  , oscillatorPhase
  , oscillatorFreq
  , oscillatorCoup
  , snapshotOscillators
  )

parseSnapshotJSON :: ByteString -> Either String Snapshot
parseSnapshotJSON bs = do
  case TE.decodeUtf8' bs of
    Left _ -> Left "invalid utf8"
    Right _ -> do
      val <- eitherDecodeStrict' bs
      parseEither parseSnapshotValue val

renderSnapshotJSON :: Snapshot -> ByteString
renderSnapshotJSON snapshot =
  let oscs = snapshotOscillators snapshot
      arr = V.fromList (map renderOscillator oscs)
  in encode (object ["oscillators" .= Array arr])

parseSnapshotValue :: Value -> Parser Snapshot
parseSnapshotValue = withObject "Snapshot" $ \o -> do
  expectKeys ["oscillators"] o
  case KM.lookup (K.fromText "oscillators") o of
    Nothing -> fail "missing field: oscillators"
    Just v -> do
      oscVals <- parseArray v
      if length oscVals > maxEntities
        then fail "size limit exceeded"
        else return ()
      entries <- mapM parseOscillator oscVals
      case mkSnapshot entries of
        Left err -> fail err
        Right snap -> return snap

parseOscillator :: Value -> Parser (EntityId, Oscillator)
parseOscillator = withObject "Oscillator" $ \o -> do
  expectKeys ["id", "phase", "freq", "coup"] o
  eid <- parseDecField "id" o
  ph <- parseDecField "phase" o
  fr <- parseDecField "freq" o
  cp <- parseDecField "coup" o
  case mkEntityId eid of
    Left err -> fail err
    Right eid' ->
      case mkOscillator (Q16_16 ph) (Q8_24 fr) (Q2_30 cp) of
        Left err -> fail err
        Right osc -> return (eid', osc)

renderOscillator :: (EntityId, Oscillator) -> Value
renderOscillator (eid, osc) =
  object
    [ "id" .= decText (entityIdValue eid)
    , "phase" .= decText (unQ16_16 (oscillatorPhase osc))
    , "freq" .= decText (unQ8_24 (oscillatorFreq osc))
    , "coup" .= decText (unQ2_30 (oscillatorCoup osc))
    ]

parseDecField :: Text -> KM.KeyMap Value -> Parser Int32
parseDecField key o =
  case KM.lookup (K.fromText key) o of
    Nothing -> fail ("missing field: " ++ T.unpack key)
    Just (String t) ->
      case parseDecInt32 (T.unpack t) of
        Left err -> fail err
        Right n -> return n
    Just _ -> fail ("non-string integer: " ++ T.unpack key)

parseArray :: Value -> Parser [Value]
parseArray (Array v) = return (V.toList v)
parseArray _ = fail "expected array"

expectKeys :: [Text] -> KM.KeyMap Value -> Parser ()
expectKeys required o =
  let keys = sort (map K.toText (KM.keys o))
      req = sort required
  in if keys == req
       then return ()
       else fail "unknown or missing fields"

decText :: Int32 -> Text
decText = T.pack . show
