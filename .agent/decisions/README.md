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
| [0002](0002-canonical-and-ephemeral-refs.md) | Canonical fixtures pin `@v1`; self-test refs pin the ci-gates SHA | Accepted |
| [0003](0003-fixture-manifest-and-assertions.md) | `fixtures.json` manifests expected jobs and negative-fixture intent | Accepted |
| [0004](0004-consumer-tooling-baseline.md) | Fixture branches consume the ci-gates baseline with a pinned wrapper and lockfile | Accepted |
