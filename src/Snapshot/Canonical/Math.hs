module Snapshot.Canonical.Math
  ( Q16_16(..)
  , Q8_24(..)
  , Q2_30(..)
  , piQ16_16
  , twoPiQ16_16
  , addInt32Wrap
  , wrapPhase
  , parseDecInt32
  ) where

import Data.Int (Int32, Int64)
import Data.Char (isDigit)
import Text.Read (readMaybe)

newtype Q16_16 = Q16_16 { unQ16_16 :: Int32 } deriving (Eq, Ord, Show)
newtype Q8_24  = Q8_24  { unQ8_24  :: Int32 } deriving (Eq, Ord, Show)
newtype Q2_30  = Q2_30  { unQ2_30  :: Int32 } deriving (Eq, Ord, Show)

piQ16_16 :: Q16_16
piQ16_16 = Q16_16 205887

twoPiQ16_16 :: Q16_16
twoPiQ16_16 = Q16_16 411774

addInt32Wrap :: Int32 -> Int32 -> Int32
addInt32Wrap a b = fromIntegral ((fromIntegral a :: Int64) + (fromIntegral b :: Int64))

wrapPhase :: Q16_16 -> Q16_16
wrapPhase (Q16_16 x) =
  let m :: Int64
      m = fromIntegral (unQ16_16 twoPiQ16_16)
      p :: Int64
      p = fromIntegral (unQ16_16 piQ16_16)
      v :: Int64
      v = fromIntegral x
      r :: Int64
      r = v `mod` m
      r' = if r >= p then r - m else r
  in Q16_16 (fromIntegral r')

parseDecInt32 :: String -> Either String Int32
parseDecInt32 s
  | null s = Left "empty"
  | s == "-0" = Left "negative zero"
  | otherwise =
      let (signPart, digitsPart) = if head s == '-' then ("-", tail s) else ("", s)
      in if null digitsPart
           then Left "no digits"
           else if any (not . isDigit) digitsPart
             then Left "non-digit"
             else if length digitsPart > 1 && head digitsPart == '0'
               then Left "leading zeros"
               else case readMaybe (signPart ++ digitsPart) :: Maybe Integer of
                      Nothing -> Left "parse"
                      Just n ->
                        if n < toInteger (minBound :: Int32) || n > toInteger (maxBound :: Int32)
                          then Left "out of range"
                          else Right (fromIntegral n)
