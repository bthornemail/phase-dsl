# Protocol Spec Summary (v1)

## Binary format

From `Snapshot.Canonical.Binary`:

- Magic: `CSNP` (4 bytes)
- Version: `u32` (currently `1`)
- Count: `u32`
- Repeated records: `entity_id i32`, `phase i32`, `freq i32`, `coup i32` (little-endian words)

Encoding requirements:

- Entries are canonicalized by ID sort order
- Duplicate IDs are rejected
- Snapshot entity count must not exceed `maxEntities`

Decoding requirements:

- Magic/version validation
- Size and trailing-byte checks
- Model-level validation after decode

## Hashing

`hashSnapshot` computes `SHA-256(encodeSnapshot(snapshot))`.

## JSON boundary

From `Snapshot.Canonical.JSON`:

- Top-level shape: exactly `{ "oscillators": [...] }`
- Oscillator fields: exactly `id`, `phase`, `freq`, `coup`
- All numeric values encoded as decimal strings
- Unknown or missing fields rejected
- UTF-8 must be valid

## Invariants

From `INVARIANTS.md` and code:

- Binary hash is authoritative
- JSON never defines truth
- Phase domain is `[-pi, pi)` with `piQ16_16 = 205887`
- Canonical ordering by entity id
- Size bound: `maxEntities = 10000`
