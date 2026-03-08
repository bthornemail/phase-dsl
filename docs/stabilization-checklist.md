# Stabilization Checklist

Ordered plan to restore a passing, compliance-verifiable state.

1. Fix cabal dependency graph
- Add `vector` to `build-depends` for the library stanza.

2. Resolve model abstraction mismatch
- Choose one consistent strategy:
  - Export constructors from `Model`, or
  - Stop constructor pattern-matching in `Binary` and use exported accessors/builders only.

3. Repair `test/Spec.hs`
- Remove or relocate malformed trailing block after `encodeOsc`.
- Ensure `checkGoldenJson` includes full decode/re-encode path in valid scope.

4. Re-run baseline verification
- `cabal test`
- `./repro.sh`

5. Confirm compliance matrix
- Golden parity (`empty`, `one`, `two`)
- Hash lock checks
- Bad fixture rejections
- Size limit behavior

6. Freeze and document status
- Update `docs/known-issues.md` to resolved state
- Add final command outputs and date to `docs/metrics-and-compliance.md`
