# Architecture Decision Records

Authoritative record of accepted decisions for `ci-gates-fixtures`. The platform
decisions remain authoritative in the
[`ci-gates` ADR index](https://github.com/richardmoalic/ci-gates/tree/main/.agent/decisions);
these records cover only repository-local choices.

## Format

Each record uses: Title, Status (`Proposed` · `Accepted` · `Superseded` ·
`Deprecated`), Date, Context, Decision, Rationale, Consequences. One file per
decision: `NNNN-kebab-title.md`.

## Index

| ADR | Title | Status |
|---|---|---|
| [0001](0001-fixture-repository-layout.md) | One consumer root per branch in a dedicated fixtures repository | Accepted |
| [0002](0002-canonical-and-ephemeral-refs.md) | Canonical fixtures pin `@v1`; self-test refs pin the ci-gates SHA | Accepted; amended by 0005 |
| [0003](0003-fixture-manifest-and-assertions.md) | `fixtures.json` manifests expected jobs and negative-fixture intent | Accepted; amended by 0005 |
| [0004](0004-consumer-tooling-baseline.md) | Fixture branches consume the ci-gates baseline with a pinned wrapper and lockfile | Accepted |
| [0005](0005-pre-v1-bootstrap-fixture-branches.md) | Pre-v1 SHA-pinned bootstrap fixture branches | Accepted; amended by 0006; bootstrap phase completed 2026-12-18 |
| [0006](0006-quality-negative-fixture-branch-protection.md) | Quality-negative fixture branch protection | Accepted |
