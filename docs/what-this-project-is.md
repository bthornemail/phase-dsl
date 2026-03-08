# What This Project Is

## Project definition

PhaseDSL (package: `canonical-snapshot`) is a Haskell library implementing a canonical snapshot protocol for oscillator state. It defines:

- A strict in-memory model (`EntityId`, `Oscillator`, `Snapshot`)
- A canonical binary encoding and decoding pipeline
- A strict JSON boundary format for interchange/editing
- SHA-256 snapshot hashing over canonical binary bytes

## Core domain model

A snapshot is an ordered set of oscillator records:

- `id` (int32, non-negative)
- `phase` (`Q16_16`, range `[-pi, pi)`)
- `freq` (`Q8_24` int32 carrier)
- `coup` (`Q2_30` int32 carrier)

Model constructors enforce key constraints:

- No duplicate entity IDs
- Snapshot size limit (`maxEntities = 10000`)
- Phase is in canonical range

## Non-goals (v1)

- No simulation stepping engine in this library
- No networking or distributed consensus layer
- No performance benchmarking harness in current repo
- No authoritative semantics from JSON ordering/formatting

## Versioning stance

`V1-FREEZE.md` defines v1 as immutable at the binary/hash level. Any protocol-shape change requires a major version.
