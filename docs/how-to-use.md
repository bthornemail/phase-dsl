# How To Use

## Prerequisites

- GHC/Cabal toolchain compatible with `canonical-snapshot.cabal`

## Typical contributor workflow

1. Build/test:

```bash
cabal test
```

2. Verify golden hashes directly:

```bash
./repro.sh
```

## Library usage pattern

Construct validated model values, then encode/hash:

```haskell
import Snapshot.Canonical.Math (Q16_16(..), Q8_24(..), Q2_30(..))
import Snapshot.Canonical.Model (mkEntityId, mkOscillator, mkSnapshot)
import Snapshot.Canonical.Binary (encodeSnapshot, decodeSnapshot, hashSnapshot)

-- Build one oscillator snapshot
Right eid <- pure (mkEntityId 1)
Right osc <- pure (mkOscillator (Q16_16 (-205887)) (Q8_24 0) (Q2_30 1))
Right snap <- pure (mkSnapshot [(eid, osc)])
Right bytes <- pure (encodeSnapshot snap)
Right h <- pure (hashSnapshot snap)
Right snap2 <- pure (decodeSnapshot bytes)
```

## JSON boundary usage

`parseSnapshotJSON` accepts strict JSON fixtures like:

```json
{"oscillators":[{"id":"1","phase":"-205887","freq":"0","coup":"1"}]}
```

`renderSnapshotJSON` emits the same semantic shape with decimal-string integer fields.

## Fixture sets

- Valid corpus: `golden/empty|one|two.json` and matching `.snapshot.bin` + `.hash.txt`
- Invalid corpus: `bad/*.json` (duplicate IDs, leading zeros, bad UTF-8, unknown fields, range violations)
