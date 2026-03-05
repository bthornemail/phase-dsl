module Main (main) where

import Data.ByteString (ByteString)
import qualified Data.ByteString as BS
import Data.Char (intToDigit)
import Data.Int (Int32)
import Data.List (nub)
import Data.Word (Word8)
import System.Exit (die)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Snapshot.Canonical.Binary (encodeSnapshot, decodeSnapshot, hashSnapshot)
import Snapshot.Canonical.JSON (parseSnapshotJSON, renderSnapshotJSON)
import Snapshot.Canonical.Math (Q16_16(..), Q8_24(..), Q2_30(..), wrapPhase, parseDecInt32, piQ16_16)
import Snapshot.Canonical.Model (EntityId(..), Oscillator(..), Snapshot(..), maxEntities, mkEntityId, mkOscillator, mkSnapshot)
import Test.QuickCheck

instance Arbitrary Q16_16 where
  arbitrary = do
    let Q16_16 piV = piQ16_16
    n <- choose (negate piV, piV - 1)
    return (Q16_16 n)

instance Arbitrary Q8_24 where
  arbitrary = Q8_24 <$> arbitrary

instance Arbitrary Q2_30 where
  arbitrary = Q2_30 <$> arbitrary

instance Arbitrary Oscillator where
  arbitrary = do
    ph <- arbitrary
    fr <- arbitrary
    cp <- arbitrary
    case mkOscillator ph fr cp of
      Left _ -> arbitrary
      Right osc -> return osc

instance Arbitrary Snapshot where
  arbitrary = do
    n <- choose (0, 10)
    ids <- uniqueIds n
    oscs <- vectorOf (length ids) arbitrary
    case mkSnapshot (zip ids oscs) of
      Left _ -> arbitrary
      Right snap -> return snap

main :: IO ()
main = do
  quickCheck prop_wrapIdempotent
  quickCheck prop_wrapInRange
  quickCheck prop_parseRoundTrip
  quickCheck prop_leadingZerosRejected
  quickCheck prop_encodeDecodeRoundTrip
  quickCheck prop_encodeDeterministic
  quickCheck prop_sortingLaw
  quickCheck prop_encodeDecodeEncode
  quickCheckWith stdArgs { maxSuccess = 10000 } prop_encodeDecodeEncode
  quickCheck prop_emptyHashLock
  checkGoldenEmpty
  checkGoldenOne
  checkGoldenTwo
  checkGoldenJson "empty"
  checkGoldenJson "one"
  checkGoldenJson "two"
  checkBadJson "leading-zeros" "leading zeros"
  checkBadJson "duplicate-id" "duplicate entity id"
  checkBadJson "wrong-pi" "phase out of range"
  checkBadJson "unknown-field" "unknown or missing fields"
  checkBadJson "self-relationship" "unknown or missing fields"
  checkBadJson "invalid-utf8" "invalid utf8"
  checkSizeLimit

prop_wrapIdempotent :: Q16_16 -> Bool
prop_wrapIdempotent x = wrapPhase (wrapPhase x) == wrapPhase x

prop_wrapInRange :: Q16_16 -> Bool
prop_wrapInRange x =
  let Q16_16 v = wrapPhase x
      Q16_16 piV = piQ16_16
  in v >= (-piV) && v < piV

prop_parseRoundTrip :: Int32 -> Bool
prop_parseRoundTrip n = parseDecInt32 (show n) == Right n

prop_leadingZerosRejected :: Positive Int32 -> Property
prop_leadingZerosRejected (Positive n) =
  n >= 10 ==> parseDecInt32 ('0' : show n) == Left "leading zeros"

prop_encodeDecodeRoundTrip :: Snapshot -> Property
prop_encodeDecodeRoundTrip s =
  case encodeSnapshot s of
    Left _ -> property False
    Right bytes ->
      case decodeSnapshot bytes of
        Left _ -> property False
        Right s' -> property (s' == s)

prop_encodeDeterministic :: Snapshot -> Property
prop_encodeDeterministic s =
  case (encodeSnapshot s, encodeSnapshot s) of
    (Right a, Right b) -> property (a == b)
    _ -> property False

prop_sortingLaw :: Snapshot -> Property
prop_sortingLaw s@(Snapshot xs) =
  case mkSnapshot (reverse xs) of
    Left _ -> property False
    Right s' ->
      case (encodeSnapshot s, encodeSnapshot s') of
        (Right a, Right b) -> property (a == b)
        _ -> property False

prop_encodeDecodeEncode :: Snapshot -> Property
prop_encodeDecodeEncode s =
  case encodeSnapshot s of
    Left _ -> property False
    Right bytes ->
      case decodeSnapshot bytes of
        Left _ -> property False
        Right s' ->
          case encodeSnapshot s' of
            Left _ -> property False
            Right bytes' -> property (bytes' == bytes)

prop_emptyHashLock :: Property
prop_emptyHashLock =
  case mkSnapshot [] of
    Left _ -> property False
    Right emptySnap ->
      case hashSnapshot emptySnap of
        Left _ -> property False
        Right h -> property (toHex h == emptySnapshotHash)

emptySnapshotHash :: String
emptySnapshotHash = "d622e42be0989c5d9891625be9f22f345db52576dcd7fbbcc0900e15a0102084"

uniqueIds :: Int -> Gen [EntityId]
uniqueIds n = do
  raw <- vectorOf n (choose (0, maxBound :: Int32))
  let ids = nub raw
  mapM mkId ids
  where
    mkId x =
      case mkEntityId x of
        Left _ -> mkId 0
        Right eid -> return eid

toHex :: ByteString -> String
toHex bs = BS.foldr (\w acc -> hexByte w ++ acc) "" bs

hexByte :: Word8 -> String
hexByte w =
  let hi = intToDigit (fromIntegral (w `div` 16))
      lo = intToDigit (fromIntegral (w `mod` 16))
  in [hi, lo]

checkGoldenEmpty :: IO ()
checkGoldenEmpty = do
  case mkSnapshot [] of
    Left err -> die ("golden empty: " ++ err)
    Right snap -> checkGolden "empty" snap

checkGoldenOne :: IO ()
checkGoldenOne = do
  let ph = Q16_16 (-205887)
      fr = Q8_24 0
      cp = Q2_30 1
  case (mkEntityId 1, mkOscillator ph fr cp) of
    (Right eid, Right osc) ->
      case mkSnapshot [(eid, osc)] of
        Left err -> die ("golden one: " ++ err)
        Right snap -> checkGolden "one" snap
    _ -> die "golden one: invalid constructor"

checkGoldenTwo :: IO ()
checkGoldenTwo = do
  let a = (2, Q16_16 205886, Q8_24 1, Q2_30 (-123))
      b = (1, Q16_16 0, Q8_24 (-1), Q2_30 123)
  case (mkEntry a, mkEntry b) of
    (Right e1, Right e2) ->
      case mkSnapshot [e1, e2] of
        Left err -> die ("golden two: " ++ err)
        Right snap -> checkGolden "two" snap
    _ -> die "golden two: invalid constructor"

mkEntry :: (Int32, Q16_16, Q8_24, Q2_30) -> Either String (EntityId, Oscillator)
mkEntry (eidN, ph, fr, cp) = do
  eid <- mkEntityId eidN
  osc <- mkOscillator ph fr cp
  return (eid, osc)

checkGolden :: String -> Snapshot -> IO ()
checkGolden name snap = do
  bytes <- readBinary ("golden/" ++ name ++ ".snapshot.bin")
  expectedHash <- readHash ("golden/" ++ name ++ ".hash.txt")
  case encodeSnapshot snap of
    Left err -> die ("golden " ++ name ++ ": encode error " ++ show err)
    Right encoded -> do
      if encoded /= bytes
        then die ("golden " ++ name ++ ": bytes mismatch")
        else return ()
  case decodeSnapshot bytes of
    Left err -> die ("golden " ++ name ++ ": decode error " ++ show err)
    Right snap' ->
      if snap' /= snap
        then die ("golden " ++ name ++ ": decode mismatch")
        else return ()
  case hashSnapshot snap of
    Left err -> die ("golden " ++ name ++ ": hash error " ++ show err)
    Right h ->
      if toHex h /= expectedHash
        then die ("golden " ++ name ++ ": hash mismatch")
        else return ()

readBinary :: FilePath -> IO ByteString
readBinary = BS.readFile

readHash :: FilePath -> IO String
readHash path = do
  t <- TIO.readFile path
  return (T.unpack (T.strip t))

checkGoldenJson :: String -> IO ()
checkGoldenJson name = do
  jsonBytes <- readBinary ("golden/" ++ name ++ ".json")
  binBytes <- readBinary ("golden/" ++ name ++ ".snapshot.bin")
  case parseSnapshotJSON jsonBytes of
    Left err -> die ("golden json " ++ name ++ ": parse error " ++ err)
    Right snap ->
      case encodeSnapshot snap of
        Left err -> die ("golden json " ++ name ++ ": encode error " ++ show err)
        Right encoded ->
          if encoded /= binBytes
            then die ("golden json " ++ name ++ ": binary mismatch")
        else return ()

checkBadJson :: String -> String -> IO ()
checkBadJson name expected = do
  jsonBytes <- readBinary ("bad/" ++ name ++ ".json")
  case parseSnapshotJSON jsonBytes of
    Left err ->
      if err == expected
        then return ()
        else die ("bad json " ++ name ++ ": expected " ++ expected ++ " got " ++ err)
    Right _ -> die ("bad json " ++ name ++ ": expected failure")

checkSizeLimit :: IO ()
checkSizeLimit = do
  let jsonBytes = largeJson (maxEntities + 1)
  case parseSnapshotJSON jsonBytes of
    Left err ->
      if err == "size limit exceeded"
        then return ()
        else die ("size limit: expected size limit exceeded got " ++ err)
    Right _ -> die "size limit: expected failure"

largeJson :: Int -> ByteString
largeJson n =
  let header = BS.pack (map (fromIntegral . fromEnum) "{\"oscillators\":[")
      footer = BS.pack (map (fromIntegral . fromEnum) "]}")
      items = BS.intercalate (BS.singleton (fromIntegral (fromEnum ','))) (map encodeOsc [0..n-1])
  in BS.concat [header, items, footer]

encodeOsc :: Int -> ByteString
encodeOsc i =
  let body = "{\"id\":\"" ++ show i ++ "\",\"phase\":\"0\",\"freq\":\"0\",\"coup\":\"0\"}"
  in BS.pack (map (fromIntegral . fromEnum) body)
  case decodeSnapshot binBytes of
    Left err -> die ("golden json " ++ name ++ ": decode error " ++ show err)
    Right snap -> do
      let jsonOut = renderSnapshotJSON snap
      case parseSnapshotJSON jsonOut of
        Left err -> die ("golden json " ++ name ++ ": reparse error " ++ err)
        Right snap' ->
          case encodeSnapshot snap' of
            Left err -> die ("golden json " ++ name ++ ": re-encode error " ++ show err)
            Right encoded ->
              if encoded /= binBytes
                then die ("golden json " ++ name ++ ": re-encode mismatch")
                else return ()
