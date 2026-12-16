# ADR-0004: Fixture branches consume the ci-gates baseline with a pinned wrapper and lockfile

- Status: Accepted
- Date: 2026-12-16

## Context

Fixture results are only reproducible if every branch resolves the same locked
tools as real consumers. `ci-gates` maintains one baseline manifest and
multi-architecture lockfile; consumers include that manifest and commit the
committed `bin/mise` wrapper plus their own lockfile. Duplicating tool versions
in fixture branches would hide drift and weakens the product contract being
tested.

## Decision

- Commit the same `bin/mise` wrapper as `ci-gates` on `main`, including its
  pinned `MISE_VERSION`. Fixture branches inherit the wrapper and must not
  replace it with a floating download.
- Each fixture branch includes the `ci-gates` baseline manifest from
  `git::https://github.com/richardmoalic/ci-gates.git//mise/ci.toml` with a
  pinned ref, enables `lockfile = true`, lists `linux-x64`, `linux-arm64`,
  `macos-x64`, and `macos-arm64`, and commits its generated `mise.lock`.
- `main` includes the baseline with a full `ci-gates` commit SHA while no `v1`
  tag exists, so bootstrap validation is reproducible. Canonical fixture
  branches switch to `?ref=v1` after the platform release.
- `main` does not define `ci:build` or `ci:test`. Target language runtimes,
  build tasks, tests, and image definitions live only on fixture branches.
- Do not hardcode tool versions in fixture workflows. Platform tools come from
  the baseline include and lockfile; language-specific runtimes are added on
  the relevant fixture branch and locked there.

## Rationale

Including the shared baseline keeps one source of tool truth and reproduces the
consumer onboarding contract. A per-branch lockfile captures the selected tools
and platforms without coupling fixture branches to each other or to `main`.
Keeping build tasks off `main` prevents the metadata branch from accidentally
acting as a consumer.

## Consequences

- Updating the platform baseline requires updating each fixture branch's
  include ref and regenerating its `mise.lock`; canonical branches track `v1`.
- The repository root on each fixture branch has the same layout as a real
  consumer, so self-test exercises the production contract.
- The bootstrap `main` branch is not directly runnable by the consumer pipeline
  until a fixture branch is checked out.
