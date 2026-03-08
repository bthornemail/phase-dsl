# Known Issues

This file documents current blockers observed from `cabal test` in the present repository state.

## Build/test blockers

1. Missing dependency declaration for `vector`
- Error class: `Could not load module Data.Vector`
- Location: `src/Snapshot/Canonical/JSON.hs`
- Cause: `Data.Vector` is imported, but `vector` is not listed in `build-depends`.

2. Constructor/export mismatch in `Binary`
- Error class: constructors not in scope (`Snapshot`, `EntityId`, `Oscillator`)
- Location: `src/Snapshot/Canonical/Binary.hs`
- Cause: `Model` exports types abstractly, while `Binary` pattern-matches constructors.

3. Malformed trailing test block
- Symptom: `test/Spec.hs` contains unreachable/invalid trailing lines after `encodeOsc` that reference out-of-scope variables (`binBytes`, `name`).
- Impact: even after earlier compile issues are fixed, test module likely still fails parse/type checking.

## Operational implication

Until these are resolved, the repository cannot assert v1 compliance by executing its own full test suite, despite having a defined golden corpus and invariants.
