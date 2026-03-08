# Why It Matters

This project matters because it turns state representation into a verifiable protocol boundary.

## Operational value

- Deterministic replay: same snapshot data yields the same canonical bytes and hash.
- Cross-implementation trust: any implementation can verify by reproducing golden bytes/hashes.
- Stable auditability: hash is computed from canonical binary only, so semantic drift is detectable.
- Strict input hygiene: malformed or ambiguous JSON is rejected early.

## Why canonical binary authority matters

`INVARIANTS.md` and `JSON-BOUNDARY.md` lock the rule that binary hash is authoritative and JSON is non-authoritative. This avoids divergence from parser quirks or formatting differences.

## Why this is important for larger systems

Canonical snapshots are suitable as deterministic checkpoints for systems that need:

- Reproducible execution traces
- Content-addressed state references
- Protocol-level compliance testing via golden corpora
