module Snapshot.Canonical.Binary
  ( EncodeError(..)
  , DecodeError(..)
  , encodeSnapshot
  , decodeSnapshot
  , hashSnapshot
  ) where

-- Binary layout (little-endian):
--   magic "CSNP" (4 bytes)
--   version u32
--   count u32
--   repeated entries:
--     entity_id i32, phase i32, freq i32, coup i32

import Crypto.Hash (Digest, SHA256, hash)
import Data.ByteArray (convert)
import Data.ByteString (ByteString)
import qualified Data.ByteString as BS
import qualified Data.ByteString.Lazy as BL
import Data.Binary.Get (Get, getByteString, getWord32le, runGetOrFail)
import Data.Binary.Put (Put, putByteString, putWord32le, runPut)
import Data.Int (Int32)
import Data.List (sortOn)
import Data.Word (Word32)
import Snapshot.Canonical.Math (Q16_16(..), Q8_24(..), Q2_30(..))
import Snapshot.Canonical.Model (EntityId(..), Oscillator(..), Snapshot(..), maxEntities, mkEntityId, mkOscillator, mkSnapshot)

data EncodeError
  = EncodeDuplicateEntityId
  | EncodeCountOverflow
  | EncodeSizeLimitExceeded
  deriving (Eq, Show)

data DecodeError
  = DecodeInvalidMagic
  | DecodeUnsupportedVersion Word32
  | DecodeCountOverflow
  | DecodeSizeLimitExceeded
  | DecodeTrailingBytes Int
  | DecodeInvalidModel String
  | DecodeGetError String
  deriving (Eq, Show)

magic :: ByteString
magic = BS.pack [0x43, 0x53, 0x4e, 0x50] -- "CSNP"

version :: Word32
version = 1

encodeSnapshot :: Snapshot -> Either EncodeError ByteString
encodeSnapshot (Snapshot osc) = do
  let sorted = sortOn fst osc
  if hasDuplicateIds sorted
    then Left EncodeDuplicateEntityId
    else do
      let count = length sorted
      if count > maxEntities
        then Left EncodeSizeLimitExceeded
        else if count > fromIntegral (maxBound :: Word32)
        then Left EncodeCountOverflow
        else Right (BL.toStrict (runPut (putSnapshot (fromIntegral count) sorted)))

decodeSnapshot :: ByteString -> Either DecodeError Snapshot
decodeSnapshot bs =
  case runGetOrFail getSnapshot (BL.fromStrict bs) of
    Left (_, _, err) -> Left (mapDecodeError err)
    Right (remaining, _, snapshot) ->
      if BL.null remaining
        then Right snapshot
        else Left (DecodeTrailingBytes (fromIntegral (BL.length remaining)))

hashSnapshot :: Snapshot -> Either EncodeError ByteString
hashSnapshot snapshot = do
  bytes <- encodeSnapshot snapshot
  let digest :: Digest SHA256
      digest = hash bytes
  Right (convert digest)

putSnapshot :: Word32 -> [(EntityId, Oscillator)] -> Put
putSnapshot count entries = do
  putByteString magic
  putWord32le version
  putWord32le count
  mapM_ putEntry entries

putEntry :: (EntityId, Oscillator) -> Put
putEntry (EntityId eid, Oscillator (Q16_16 ph) (Q8_24 fr) (Q2_30 cp)) = do
  putWord32le (int32ToWord32 eid)
  putWord32le (int32ToWord32 ph)
  putWord32le (int32ToWord32 fr)
  putWord32le (int32ToWord32 cp)

getSnapshot :: Get Snapshot
getSnapshot = do
  mg <- getByteString 4
  if mg /= magic
    then fail "magic"
    else do
      ver <- getWord32le
      if ver /= version
        then fail ("version:" ++ show ver)
        else do
          count <- getWord32le
          if count > fromIntegral (maxBound :: Int)
            then fail "count overflow"
            else if fromIntegral count > maxEntities
              then fail "size limit exceeded"
            else do
              entries <- sequence (replicate (fromIntegral count) getEntry)
              case mkSnapshot entries of
                Left err -> fail ("model:" ++ err)
                Right snap -> return snap

getEntry :: Get (EntityId, Oscillator)
getEntry = do
  eidW <- getWord32le
  phW <- getWord32le
  frW <- getWord32le
  cpW <- getWord32le
  let eid = word32ToInt32 eidW
      ph = word32ToInt32 phW
      fr = word32ToInt32 frW
      cp = word32ToInt32 cpW
  case mkEntityId eid of
    Left err -> fail ("entity id:" ++ err)
    Right eid' ->
      case mkOscillator (Q16_16 ph) (Q8_24 fr) (Q2_30 cp) of
        Left err -> fail ("oscillator:" ++ err)
        Right osc -> return (eid', osc)

hasDuplicateIds :: [(EntityId, Oscillator)] -> Bool
hasDuplicateIds xs =
  let ids = map fst xs
  in length ids /= length (uniqueSorted ids)

uniqueSorted :: Ord a => [a] -> [a]
uniqueSorted [] = []
uniqueSorted (x:xs) = x : uniqueSorted (dropWhile (== x) xs)

int32ToWord32 :: Int32 -> Word32
int32ToWord32 = fromIntegral

word32ToInt32 :: Word32 -> Int32
word32ToInt32 w =
  let i = (fromIntegral w :: Int32)
  in i

mapDecodeError :: String -> DecodeError
mapDecodeError err =
  case err of
    "magic" -> DecodeInvalidMagic
    "count overflow" -> DecodeCountOverflow
    "size limit exceeded" -> DecodeSizeLimitExceeded
    _ ->
      case stripPrefix "version:" err of
        Just v ->
          case readMaybeWord32 v of
            Just ver -> DecodeUnsupportedVersion ver
            Nothing -> DecodeGetError err
        Nothing ->
          case stripPrefix "model:" err of
            Just msg -> DecodeInvalidModel msg
            Nothing ->
              case stripPrefix "entity id:" err of
                Just msg -> DecodeInvalidModel msg
                Nothing ->
                  case stripPrefix "oscillator:" err of
                    Just msg -> DecodeInvalidModel msg
                    Nothing -> DecodeGetError err

stripPrefix :: String -> String -> Maybe String
stripPrefix [] ys = Just ys
stripPrefix _ [] = Nothing
stripPrefix (x:xs) (y:ys)
  | x == y = stripPrefix xs ys
  | otherwise = Nothing

readMaybeWord32 :: String -> Maybe Word32
readMaybeWord32 s =
  case reads s of
    [(n, "")] -> Just n
    _ -> Nothing
