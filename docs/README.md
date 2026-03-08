# PhaseDSL Documentation

This folder is the implementation-facing documentation for the canonical snapshot kernel.

## Reading order

1. `what-this-project-is.md`
2. `why-it-matters.md`
3. `protocol-spec-summary.md`
4. `how-to-use.md`
5. `metrics-and-compliance.md`
6. `known-issues.md`
7. `stabilization-checklist.md`

## Current status

The codebase is a working protocol model with a defined golden corpus, but the current `cabal test` run is failing. See `known-issues.md` for exact failures and `stabilization-checklist.md` for recovery steps.

## Source of truth

- Implementation modules under `src/Snapshot/Canonical/*`
- Golden fixtures under `golden/`
- Negative fixtures under `bad/`
- Invariants and boundary docs at repository root (`INVARIANTS.md`, `JSON-BOUNDARY.md`, `V1-FREEZE.md`)

`dev-docs/` contains design/research context; `docs/` is the practical implementation guide.
