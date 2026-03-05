# Canonical Snapshot Invariants

- Binary hash is authoritative.
- JSON is non-authoritative and never defines truth.
- Encoding is bijective for valid snapshots.
- Canonical ordering is total by entity id.
- All integers in JSON are decimal strings (no numbers).
- Fixed-point scales are implicit and never serialized as metadata.
- Integer arithmetic uses fixed-width wrap semantics.
- Phase domain is [-π, π) in Q16_16.
- Duplicate entity ids are forbidden.
- Snapshot size is bounded (maxEntities = 10_000).
