# ADR-0005: Pre-v1 SHA-pinned bootstrap fixture branches

- Status: Accepted (bootstrap phase completed 2026-12-18)
- Date: 2026-12-16
- Amends: ADR-0002, ADR-0003

## Context

The `ci-gates` v1 Definition of Done requires fixture self-test evidence before
the platform release, but ADR-0002 defines canonical fixture branches as pinned
to `@v1`/`?ref=v1` and PRD RP-7 previously prohibited canonical fixture branches
from existing before `v1`. That created a circular dependency: v1 could not be
validated against fixtures, and fixtures could not be created against v1.

Two bootstrap options were compared:

- allow canonical-named fixture branches pinned to a full `ci-gates` commit SHA
  before v1, then promote them to `@v1` after release;
- keep canonical branches absent and add a separate template/source mechanism
  for ephemeral `e2e/<run-id>/<fixture>` branches.

The template option introduced a second source of truth, extra harness
complexity, and drift risk between templates and canonical branches. Allowing
SHA-pinned bootstrap fixture branches preserves the real consumer root shape and
lets the self-test harness exercise fixture content before v1.

## Decision

- Before platform `v1`, fixture branches may exist under their final canonical
  names (`app`, `single-image`, `positive-vex`, `negative-*`) as **bootstrap
  fixture branches**.
- Bootstrap fixture branches pin both the `ci-gates` baseline include and every
  reusable workflow to the same full 40-character `ci-gates` commit SHA. They
  never use `@main`, floating tags, or branch refs.
- Bootstrap branches are complete consumer roots. Quality-passing branches
  remain protected by `fixture-branches-ruleset` (signed commits, pull requests,
  strict required consumer check `ci / quality / quality`, no bypass actors).
  The intentionally quality-failing `negative-contract`, `negative-pin`, and
  `negative-lock` branches are protected by the zero-bypass
  `quality-negative-fixture-branches-ruleset`, which keeps signed commits, pull
  requests, deletion and force-push blocks but omits the passing check
  (ADR-0006). The `main` metadata branch keeps its own required `quality` check;
  quality-passing fixture branches run the consumer workflow, whose check
  context is `ci / quality / quality`.
- Non-container bootstrap fixtures call `pipeline-noncontainer.yml` with only
  `actions: read`, `contents: read`, and `security-events: write`; container
  bootstrap fixtures call `pipeline.yml` with the container write scopes
  (platform ADR-0015).
- They are test fixtures, not the released-consumer compatibility baseline.
  Their role is to provide authentic fixture source content and allow pre-v1
  branch/tag validation.
- `fixtures.json` schema version 2 adds the status `bootstrap`:
  - `planned` — fixture branch not created yet;
  - `bootstrap` — pre-v1 fixture branch pinned to a full `ci-gates` SHA;
  - `active` — canonical fixture branch pinned to `@v1`/`?ref=v1` after the
    platform release;
  - `deferred` — intentionally postponed.
- The `ci-gates` self-test still creates ephemeral
  `e2e/<run-id>/<fixture>` branches from fixture branch content and rewrites
  their platform pins to the candidate full commit SHA. Ephemeral branches are
  never merged.
- After platform `v1` is released, each bootstrap branch is promoted through a
  reviewed pull request: update the baseline include to `?ref=v1`, update
  reusable workflows to `@v1`, regenerate `mise.lock`, run the full pipeline,
  update `fixtures.json` to `active`, and record the promotion. Promotion must
  not force-push or rewrite branch history.
- Any additional bootstrap fixture branch added before v1 follows the same
  rules and is listed in `fixtures.json` with status `bootstrap`.

## Rationale

Using the final branch names and real consumer roots avoids a temporary
template namespace and keeps one fixture source of truth. A full commit SHA is
already permitted by `pin-lint`; signed commits and existing rulesets preserve
integrity while allowing the pre-v1 self-test path to run. Promotion to `@v1`
is a small, reviewable pin/lockfile update after release.

## Consequences

- ADR-0002's statement that canonical fixture branches wait for `v1` is amended:
  canonical-named branches may exist pre-v1 only as SHA-pinned bootstrap
  fixtures.
- `fixtures.json` moves to `schema_version: 2`; the metadata `fixtures:check`
  task accepts `bootstrap`.
- Fixture branch content is one source of truth before and after release; the
  promotion PR updates only platform pins, lockfile, and manifest status.
- Bootstrap branches do not weaken `pin-lint`, `commit-lint`, `publish`
  write-once tags, or any platform security gate.
- After v1, the canonical baseline remains the `@v1` branches; bootstrap pins
  must not linger as active fixtures.

## Promotion completion (2026-12-18)

`ci-gates` released `v1.0.0` from `01abab37609d4263ccfd7278e4619d88f4bb7d78`
with signed `v1.0.0` and moving `v1` tags. All ten bootstrap fixture branches
were promoted to `?ref=v1`/`@v1` through reviewed pull requests #63–#72 and
`fixtures.json` marks every fixture `active`. Promotion preserved the
intentionally failing negatives (`negative-pin` keeps its floating probe action;
`negative-lock` keeps its stale lockfile). Canonical protected-branch runs
confirmed the positive baselines and intended negative gates, and `ci-gates`
self-test runs `50326032849` (PR at `5fb296e`) and `50334194461` (post-release)
asserted all ten fixtures.
