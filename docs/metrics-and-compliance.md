# Metrics and Compliance

This project is currently measured by protocol-compliance metrics.

## Compliance metrics

1. Golden binary parity
- `encodeSnapshot` output must byte-match each `golden/*.snapshot.bin` fixture.

2. Golden hash parity
- `hashSnapshot` hex must match `golden/*.hash.txt`.
- Locked empty snapshot hash:
  - `d622e42be0989c5d9891625be9f22f345db52576dcd7fbbcc0900e15a0102084`

3. Roundtrip determinism
- `encode -> decode -> encode` must preserve bytes.
- Equivalent snapshots with different input ordering must encode identically.

4. JSON boundary strictness
- `golden/*.json -> binary` must match golden binaries.
- `bad/*.json` must fail with expected validation semantics.

5. Invariant conformance
- Enforce `maxEntities = 10000`.
- Enforce phase range `[-pi, pi)`.
- Enforce decimal-string integer parsing rules.

## Current scorecard state

Current `cabal test` does not complete due compile failures, so compliance metrics are currently blocked from full execution. See `known-issues.md`.
