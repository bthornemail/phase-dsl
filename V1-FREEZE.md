# Canonical Snapshot Binary v1 — Frozen

Status: Frozen (immutable)

Scope
- This document freezes the Canonical Snapshot Binary v1 format.
- The golden corpus defines the protocol.

Normative artifacts
- golden/empty.snapshot.bin
- golden/empty.hash.txt
- golden/one.snapshot.bin
- golden/one.hash.txt
- golden/two.snapshot.bin
- golden/two.hash.txt

Compliance rule
An implementation is compliant with Canonical Snapshot Binary v1 iff it reproduces the golden corpus byte-exact and hash-exact.

Change policy
- The binary layout is immutable for v1.
- The hashes are normative.
- Any change to layout, encoding, or hashing requires a new major version (v2+).
