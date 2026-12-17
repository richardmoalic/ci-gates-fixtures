# ADR-0003: `fixtures.json` manifests expected jobs and negative-fixture intent

- Status: Accepted (amended by ADR-0005 for schema version 2 and `bootstrap` status)
- Date: 2026-12-16

## Context

Negative fixtures are only meaningful when the intended gate fails after all
upstream stages pass. Asserting only the overall workflow conclusion can hide a
regression in which `quality` fails before `scan` or `secret-scan` runs. The
`ci-gates` self-test also needs an inventory of fixture branches, their shape,
and the artifacts they must produce.

## Decision

Keep a versioned `fixtures.json` at the root of `main` as the fixture manifest.
It is not copied into fixture branches and is not read by the consumer pipeline.

Schema version 2 (amended by ADR-0005) records, for each fixture:

- `id` and `branch` — the fixture name and its canonical branch.
- `status` — `planned`, `bootstrap`, `active`, or `deferred`. `bootstrap` marks
  a pre-v1 fixture branch pinned to a full `ci-gates` SHA; `active` marks the
  released `@v1` baseline after promotion.
- `kind` — `positive`, `negative`, or `verification`.
- `has_image` — whether the fixture builds a container image.
- `expected_failure` — the expected failing pipeline job, or `null`.
- `expected_jobs` — exact expected conclusions for the fixture's acceptance
  trigger (a protected branch or tag run) across the `ci-gates` pipeline jobs
  (`quality`, `secret-scan`, `build`, `image`, `scan`, `attest`, `verify`,
  `publish`). All eight keys remain required; for fixtures using
  `pipeline-noncontainer.yml`, container-only jobs absent from that entry are
  asserted as `skipped`.
- `expected_consumer_verify` — `success`, `failure`, or `not_run`.
- `expected_artifacts` — artifacts the acceptance run must preserve.

The `ci-gates` self-test asserts every listed job and artifact, not just the
overall workflow result. Negative fixtures must show every upstream job passing
and only the intended gate failing. Positive fixtures must show all applicable
jobs passing and skipped stages recorded as `skipped`. `negative-consumer-verify`
keeps the pipeline green and expects the independent verification workflow to
fail closed.

## Rationale

A machine-readable manifest keeps expectations reviewable and prevents test
harness logic from silently drifting from fixture intent. Per-job and artifact
assertions turn "the workflow failed" into proof that the correct security gate
failed for the correct reason.

## Consequences

- Adding or changing a fixture requires a reviewed manifest update alongside
  the branch change.
- The harness must fail if a manifest entry references a missing branch or an
  unlisted fixture branch.
- Schema changes require a `schema_version` bump and updates to the harness and
  branch READMEs.
