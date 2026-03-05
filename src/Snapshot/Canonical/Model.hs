module Snapshot.Canonical.Model
  ( EntityId
  , Oscillator
  , Snapshot
  , mkEntityId
  , mkOscillator
  , mkSnapshot
  , entityIdValue
  , maxEntities
  , oscillatorPhase
  , oscillatorFreq
  , oscillatorCoup
  , snapshotOscillators
  ) where

import Data.Int (Int32)
import Data.List (sortOn)
import Snapshot.Canonical.Math (Q16_16(..), Q8_24(..), Q2_30(..), piQ16_16)

newtype EntityId = EntityId { unEntityId :: Int32 } deriving (Eq, Ord, Show)

data Oscillator = Oscillator
  { oscillatorPhase :: Q16_16
  , oscillatorFreq  :: Q8_24
  , oscillatorCoup  :: Q2_30
  } deriving (Eq, Show)

data Snapshot = Snapshot
  { snapshotOscillators :: [(EntityId, Oscillator)]
  } deriving (Eq, Show)

mkEntityId :: Int32 -> Either String EntityId
mkEntityId x
  | x < 0 = Left "negative id"
  | otherwise = Right (EntityId x)

entityIdValue :: EntityId -> Int32
entityIdValue (EntityId n) = n

mkOscillator :: Q16_16 -> Q8_24 -> Q2_30 -> Either String Oscillator
mkOscillator ph fr cp
  | not (phaseInRange ph) = Left "phase out of range"
  | otherwise = Right (Oscillator ph fr cp)

mkSnapshot :: [(EntityId, Oscillator)] -> Either String Snapshot
mkSnapshot xs =
  let sorted = sortOn fst xs
      count = length sorted
  in if count > maxEntities
       then Left "size limit exceeded"
       else if hasDuplicateIdsSorted sorted
         then Left "duplicate entity id"
         else Right (Snapshot sorted)

maxEntities :: Int
maxEntities = 10000

phaseInRange :: Q16_16 -> Bool
phaseInRange (Q16_16 v) =
  let Q16_16 piV = piQ16_16
  in v >= (-piV) && v < piV

hasDuplicateIdsSorted :: [(EntityId, Oscillator)] -> Bool
hasDuplicateIdsSorted xs =
  let ids = map fst xs
  in length ids /= length (uniqueSorted ids)

uniqueSorted :: Ord a => [a] -> [a]
uniqueSorted [] = []
uniqueSorted (x:xs) = x : uniqueSorted (dropWhile (== x) xs)
