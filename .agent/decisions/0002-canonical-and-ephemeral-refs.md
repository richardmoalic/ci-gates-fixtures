# ADR-0002: Canonical fixtures pin `@v1`; self-test refs pin the ci-gates SHA

- Status: Accepted (amended by ADR-0005 for pre-v1 bootstrap branches)
- Date: 2026-12-16

## Context

Canonical fixture branches must prove that a released `ci-gates` baseline works
for a consumer. The platform `self-test` harness must also exercise unmerged
`ci-gates` commits before release. A fixture pinned only to `@v1` cannot test a
candidate commit, while a branch pinned to `@main` violates `pin-lint`.

`workflow_dispatch` runs on branch refs, so it cannot exercise protected-tag
`publish` or PR-range `secret-scan` and `commit-lint`. `publish` also enforces
write-once tags, so repeated E2E runs need unique protected tags. On GitHub
Free, rulesets apply only to public repositories; without protection,
`github.ref_protected` is false and `attest`, `verify`, and `publish` skip.

## Decision

- Canonical fixture branches pin the `ci-gates` baseline include to `?ref=v1`
  and reusable workflows to `@v1` once platform `v1` exists. They represent the
  released-consumer compatibility baseline. Amendment ADR-0005 permits
  canonical-named fixture branches to exist before v1 as SHA-pinned bootstrap
  fixtures; they are promoted to `@v1` after release. The bootstrap metadata
  branch also pins a full `ci-gates` commit SHA and is not a fixture.
- The `ci-gates` `self-test` harness creates ephemeral branches named
  `e2e/<run-id>/<fixture>`, rewrites fixture pins to the full 40-character
  `ci-gates` commit SHA being tested, and commits with Conventional Commit
  messages. Ephemeral branches are never merged.
- Each E2E release run pushes a unique tag
  `<fixture>-e2e-<run-id>` and calls `consumer-verify.yml` against that tag.
  Tags are write-once, OCI-valid, and never reused or moved.
- The repository must remain public on GitHub Free. Wildcard rulesets protect
  canonical fixture branches, `e2e/*` branches, and E2E tag patterns so
  `github.ref_protected` is true without per-run admin API mutations.
- The harness must not weaken `pin-lint`, `commit-lint`, or `publish`
  write-once rules to make an E2E run pass. Fork PRs to `ci-gates` skip remote
  fixture dispatch and remain gated by the platform self-CI.

## Rationale

A SHA-pinned ephemeral branch tests the exact candidate commit while preserving
the canonical branches as stable `@v1` compatibility fixtures. Wildcard
rulesets and unique protected tags provide authentic `publish` and independent
verification behavior without mutating repository protection settings.

## Consequences

- The `ci-gates` self-test needs a narrowly scoped credential with
  `contents: write`, `pull_requests: write`, `actions: write`, and
  `workflows: write` on `ci-gates-fixtures` only, plus metadata read.
- Canonical fixture branches wait for the platform `v1` release; bootstrap
  metadata uses a full SHA while no release tag exists.
- Ruleset coverage is a prerequisite for E2E runs; if a ref is unprotected,
  `attest`, `verify`, and `publish` skip and the harness must fail the run.
- Ephemeral branches and tags require periodic cleanup without deleting active
  canonical fixtures.

## Amendment (2026-12-18)

The credential scope is corrected to require `actions: write` (dispatch plus
run observation) and `workflows: write` (push ephemeral commits that rewrite
`.github/workflows/ci.yml`) in addition to `contents: write` and
`pull_requests: write`, plus metadata read. The credential remains scoped to
`ci-gates-fixtures` with no ruleset or repository-administration permission.

`CI_GATES_FIXTURES_TOKEN` also has a maximum 90-day lifetime and is rotated at
least every 90 days, and immediately on suspected exposure or scope/ownership
change. Rotation creates a replacement with the same least-privilege scopes,
updates the `ci-gates` repository secret, verifies a live self-test run, and
then revokes the old token. The token is never committed, logged, or pasted.
