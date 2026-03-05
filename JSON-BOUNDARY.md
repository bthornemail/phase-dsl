# JSON Boundary — Canonical Snapshot

Status: v1 (non-authoritative)

Purpose
JSON is an interchange and editing format. Canonical binary is the only authoritative form. JSON must never influence binary rules.

Authority
- JSON is non-authoritative.
- Two JSON files that canonicalize to the same binary are equivalent.
- The binary hash is the source of truth.

Parsing rules (strict)
- Snapshot fields must use decimal strings for all integers.
- JSON numbers are forbidden for state fields.
- No floats, no exponent notation.
- Strings must pass the same decimal validation as the binary boundary.
- Unknown fields are rejected (no ignore, no warn).
- Snapshot size is bounded (maxEntities = 10_000).

Ordering
- JSON object/array ordering is not authoritative.
- Canonicalization sorts by entity id.
- JSON parsing must always normalize and validate before producing a Snapshot.

Lossless roundtrip law (semantic)
- JSON → binary → JSON must preserve the same semantic data.
- Binary is the oracle; JSON must not introduce ambiguity.

Golden fixtures
The JSON corpus maps directly to the binary golden corpus:
- golden/empty.json ↔ golden/empty.snapshot.bin
- golden/one.json ↔ golden/one.snapshot.bin
- golden/two.json ↔ golden/two.snapshot.bin

Compliance rule
An implementation is JSON-compliant iff for each golden JSON fixture:
- json → binary is byte-exact to the golden binary
- binary → json → binary is byte-exact to the golden binary
