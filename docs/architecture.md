# Architecture

Implementation-level architecture for `ci-gates-fixtures`. ADRs in
[`.agent/decisions/`](../.agent/decisions/README.md) and `ci-gates` ADR-0014 are
authoritative for decisions; this document describes the repository shape and
marks what is implemented versus planned.

## 1. Boundaries

`ci-gates` owns the platform:

- reusable consumer pipeline and stage workflows;
- quality, pin, contract, lockfile, secret-scan, SBOM, vulnerability/VEX,
  commit, attestation, verification, and publish logic;
- the shared `mise` baseline manifest and multi-architecture lockfile;
- the `self-test` harness and fixture assertions.

`ci-gates-fixtures` owns the public consumer side:

- one complete consumer root per fixture branch;
- fixture source, Dockerfiles, VEX policies, workflows, language runtimes, and
  per-branch `mise.lock` files;
- the committed fixture inventory in `fixtures.json`;
- repository metadata, rulesets, and its own metadata CI workflow.

Platform gate scripts are not copied into this repository. Fixture branches
call the pinned platform workflows and include the pinned platform baseline,
exactly like real consumers.

## 2. Repository model

`main` is metadata and coordination only. It is never a runnable consumer and
does not define `ci:build` or `ci:test` (local ADR-0001).

```text
main:
  .agent/decisions/          # local ADRs
  .agent/branches/           # branch task lists
  .github/workflows/ci.yml   # metadata validation
  docs/                      # PRD, architecture, testing, security, traps, delivery
  AGENTS.md
  README.md
  fixtures.json              # machine-readable fixture manifest
  mise.toml                  # pinned ci-gates baseline include
  mise.lock                  # four-platform lockfile for metadata tooling
  bin/mise                   # committed wrapper copied from ci-gates
```

Each fixture branch is a complete consumer root:

```text
<fixture branch>:
  .github/workflows/ci.yml   # thin caller for ci-gates pipeline.yml (container) or pipeline-noncontainer.yml (non-container)
  .vex/vex.json              # optional OpenVEX policy
  Dockerfile                 # optional, digest-pinned for image fixtures
  bin/mise
  mise.toml                  # baseline include + fixture tasks/runtimes
  mise.lock
  src/                       # minimal fixture application
```

Branch types:

| Ref | Purpose | Platform pin |
|---|---|---|
| `main` | Repository metadata and fixture manifest | `?ref=v1` |
| Canonical fixture branch (`app`, `single-image`, `positive-vex`, `negative-*`) | Long-lived compatibility fixture | `?ref=v1` and `@v1` |
| `e2e/<run-id>/<fixture>` | Ephemeral candidate-commit test ref | Full 40-character `ci-gates` SHA |
| `<fixture>-e2e-<run-id>` | Unique protected tag for publish and verification E2E | Full SHA branch content |

Before platform `v1`, fixture branches could exist under their final canonical
names as SHA-pinned bootstrap fixtures (ADR-0005). Platform `v1.0.0` was
released from `01abab3`, and all ten canonical branches plus the metadata
branch were promoted through reviewed pull requests to `@v1`/`?ref=v1`, with
`fixtures.json` marked `active`. The signed `v1.0.0` and moving `v1` tags both
resolve to `01abab3`: `app` calls `pipeline-noncontainer.yml`, while container
fixtures call `pipeline.yml` and optionally `consumer-verify.yml`.

## 3. Execution flow

The `ci-gates` self-test harness is implemented in `ci-gates` and runs on
trusted same-repository PRs, `v*` release tags, and manual dispatches. It:

1. Reads `fixtures.json` from `ci-gates-fixtures` `main` and selects
   `bootstrap`/`active` fixtures.
2. Creates an ephemeral `e2e/<run-id>/<fixture>` branch rewritten to the
   candidate full `ci-gates` SHA, using the fixture branch tree.
3. Chooses the trigger from manifest expectations: publishing image fixtures
   push a unique protected tag `<fixture>-e2e-<run-id>`; non-container fixtures
   and `negative-secret` open a PR against metadata `main` with the fixture root
   overlaid on latest `main`; other image fixtures dispatch the branch.
4. Waits for the fixture workflow and records exact per-job conclusions and
   artifacts.
5. Asserts the manifest expectations, including independent
   `consumer-verify.yml` outcomes.
6. Cleans up ephemeral branches and closes PRs while retaining write-once E2E
   tags.

Container fixtures call the platform container pipeline:

```text
quality -> secret-scan -> build -> image -> scan -> attest -> verify -> publish
```

Non-container fixtures call `pipeline-noncontainer.yml`:

```text
quality -> secret-scan -> build -> scan
```

- `app` calls `pipeline-noncontainer.yml` with only `actions: read`,
  `contents: read`, and `security-events: write`. It has no image, attest,
  verify, or publish jobs; the manifest keeps all eight job keys and treats the
  absent container-only jobs as `skipped`. Its bootstrap PR and final cleaned
  protected-branch run `50044079777` passed quality, secret-scan, build, and
  scan; after promotion to `@v1`, canonical branch run `50338801017` passed the
  same four jobs.
- `single-image` calls `pipeline.yml` and runs the full container path on a
  protected tag, then calls `consumer-verify.yml` from the same fixture workflow.
  Its pre-v1 protected-tag run `50190151125` passed quality through publish plus
  independent verification with all five artifacts. After promotion to `@v1`,
  canonical branch run `50341401433` passed quality, secret-scan, build, image,
  scan, attest, and verify (publish and independent verification skipped on
  branch push). Post-release self-test run `50334194461`, on the candidate
  `01abab3` matching `v1.0.0`, passed the full tag path in fixture run
  `50334559706` with publish and independent verification.
- Negative fixtures expect the intended gate to fail after all upstream stages
  pass.
- `negative-consumer-verify` keeps the pipeline green and expects independent
  verification to fail closed.

`publish` only runs on protected Git tags. Branch dispatch can exercise
`attest` and `verify` on protected branches, but not `publish`; the self-test
must use a protected tag for release promotion and independent verification.
GitHub validates reusable-workflow permissions at startup, even for skipped
jobs; non-container fixtures must never add `packages` or `id-token` requests to
their entry path (platform ADR-0015).

## 4. Manifest model

`fixtures.json` on `main` uses schema version 2. Each fixture records:

- `id` and `branch` — unique fixture name and canonical branch;
- `status` — `planned`, `bootstrap`, `active`, or `deferred`;
- `kind` — `positive`, `negative`, or `verification`;
- `has_image` — whether the fixture builds a container image;
- `expected_failure` — expected failing job, or `null`;
- `expected_jobs` — exact conclusions for `quality`, `secret-scan`, `build`,
  `image`, `scan`, `attest`, `verify`, and `publish`; for a non-container entry,
  container-only jobs absent from that entry are asserted as `skipped`;
- `expected_consumer_verify` — `success`, `failure`, or `not_run`;
- `expected_artifacts` — artifacts the acceptance run must preserve.

The metadata CI task `fixtures:check` validates schema version 2, unique IDs
and branches, allowed status/kind values, exact pipeline job keys and
conclusions, consumer verification values, and artifact array shape. The
`ci-gates` self-test must still fail when a manifest entry references a missing
branch or a fixture branch is missing from the manifest.

`bootstrap` status is reserved for pre-v1 branches pinned to a full `ci-gates`
SHA; `active` means the canonical `@v1`/`?ref=v1` baseline (ADR-0005). All ten
canonical fixtures are currently `active`.

`multi-image` is intentionally absent until `ci-gates` supports per-target
artifact names and multi-target pipeline outputs (ADR-0001).

## 5. Refs and repository protection

Local ADR-0002 defines the ref and protection model:

- Canonical fixture branches pin `@v1`/`?ref=v1`; all ten current canonical
  fixtures are `active` after the v1 promotion pull requests.
- Ephemeral E2E branches pin the full `ci-gates` commit SHA and use
  Conventional Commit messages so platform commit lint stays enabled.
- E2E tags are unique per run, OCI-valid (no `/`), write-once, and never moved.
- The repository is public so GitHub rulesets make `github.ref_protected` true.

The active `main-ruleset` (`29690451`) protects the default branch with:

- deletion blocked;
- non-fast-forward pushes blocked;
- signed commits required;
- strict required status check `quality`;
- pull requests required, with only `squash` and `rebase` merge methods;
- no bypass actors.

`CodeQL` is not required on this repository because no CodeQL workflow exists
here.

Four active wildcard rulesets cover fixture refs with no bypass actors:

- `fixture-branches-ruleset` (`29696605`, branches) covers `app`,
  `single-image`, `positive-vex`, `negative-secret`, `negative-cve`,
  `negative-vex`, and `negative-consumer-verify` (the `negative-*` include
  pattern minus three exclusions). It blocks deletion and non-fast-forward
  pushes, requires signed commits, requires a pull request with only `squash`
  and `rebase` merge methods, and requires the strict consumer check context
  `ci / quality / quality` before merge. The metadata `main` ruleset separately
  requires `quality`; the fixture ruleset must not use that metadata context.
- `quality-negative-fixture-branches-ruleset` (`29859092`, branches) covers
  `negative-contract`, `negative-pin`, and `negative-lock`. It blocks deletion
  and non-fast-forward pushes, requires signed commits, and requires a pull
  request with only `squash` and `rebase` merge methods. It intentionally omits
  the passing required status check so the quality-negative fixtures can be
  created, bootstrapped, and promoted while the gate itself still fails as
  asserted (ADR-0006).
- `e2e-branches-ruleset` (`29696604`, branches) covers `e2e/*` and nested
  `e2e/<run-id>/<fixture>` refs. It blocks non-fast-forward pushes; deletion
  stays allowed so the self-test can clean up ephemeral branches. It does not
  require signatures, pull requests, or status checks because the harness
  pushes ephemeral branches directly and they are never merged.
- `e2e-tags-ruleset` (`29696603`, tags) covers `*-e2e-*`. It blocks tag deletion
  and non-fast-forward updates so E2E release tags stay write-once.

`gh ruleset check` was used to confirm that `app`, `single-image`,
`positive-vex`, `negative-secret`, `negative-cve`, `negative-vex`, and
`negative-consumer-verify` resolve to `fixture-branches-ruleset`; that
`negative-contract`, `negative-pin`, and `negative-lock` resolve to the
quality-negative companion ruleset; and that `e2e/20261216-abc/single-image`
resolves to the expected ephemeral ruleset.

The `ci-gates` self-test credential is scoped to this repository only:
`contents: write` and `pull_requests: write` to create ephemeral branches and
PR-triggered checks, `actions: write` to dispatch fixtures and observe runs,
and `workflows: write` to push branch commits that modify
`.github/workflows/ci.yml`, plus metadata read. The credential has a maximum
90-day lifetime and is rotated at least every 90 days, and immediately on
suspected exposure or scope/ownership change; see `docs/security.md` for the
rotation procedure. Fork PRs to `ci-gates` skip remote fixture dispatch and
remain gated by platform self-CI.

## 6. Tooling and metadata CI

- `bin/mise` is the same pinned wrapper used by `ci-gates`; fixture branches
  inherit it and must not replace it with a floating download.
- `mise.toml` includes the `ci-gates` baseline manifest through a pinned
  `git::` reference. The metadata branch and canonical fixture branches pin
  `?ref=v1`; ephemeral E2E branches pin the candidate full commit SHA.
- `mise.lock` is committed with `linux-x64`, `linux-arm64`, `macos-x64`, and
  `macos-arm64`. The metadata lock currently contains 21 tools and 84 platform
  entries.
- Metadata CI (`.github/workflows/ci.yml`) runs with `permissions: {}`, one
  `contents: read` job, a pinned checkout action, persisted credentials
  disabled, timeout, and PR concurrency cancellation. It validates locked tool
  installation, lockfile sync, the fixture manifest, spelling, and workflows.
- Every fixture branch owns its language runtime, build/test tasks, and lockfile.
  No fixture shares a build workspace or lockfile with `main`.

## 7. Trust boundary

The fixture repository is public test infrastructure, not a trusted producer
identity by itself. The relevant trust levels remain:

| Level | Who verifies | What it proves |
|---|---|---|
| In-run `verify` | The fixture pipeline | A signature and attestation were produced and are readable |
| Independent `consumer-verify.yml` | The fixture's consumer workflow using the pinned platform toolchain | The released digest matches the expected source, builder, and identity |

Fixture branches must use the independent verification workflow for the real
trust path. Fixture tasks and fixture tools must not influence verification
logic. No fixture strengthens its permissions or weakens a platform gate to make
a run pass.

## 8. Implementation status

| Area | Status |
|---|---|
| Metadata branch (`README`, `AGENTS`, ADRs, PRD, docs) | Implemented |
| `fixtures.json` manifest and metadata validation | Implemented for schema v2 |
| Pinned `bin/mise`, baseline include, four-platform `mise.lock` | Implemented |
| Metadata CI (`quality`) | Implemented and passing |
| Default-branch ruleset on `main` | Implemented |
| Canonical fixture branches | Done: all ten branches are active at `@v1`/`?ref=v1`, promoted through reviewed PRs #63–#72; canonical branch runs validate positive and intended-negative jobs |
| Wildcard rulesets for fixture branches, `e2e/*`, and E2E tags | Implemented; `fixture-branches-ruleset` (`29696605`) requires `ci / quality / quality`; `quality-negative-fixture-branches-ruleset` (`29859092`) keeps integrity rules and omits the passing check; `e2e/*` and tag rulesets active |
| `ci-gates` `self-test` harness integration | Implemented and live: PR run `50326032849` at `5fb296e` and post-release run `50334194461` at `v1.0.0` (`01abab3`) asserted all ten fixtures; initial post-release run `50330926188` hit a transient `git-upload-pack` 403 in the `negative-consumer-verify` image job and was replaced by a new dispatch |
| Live protected-tag E2E | Validated on `single-image` (pre-v1 run `50190151125`, five artifacts; post-release self-test fixture run `50334559706`), `positive-vex` (run `50187635427` and post-release fixture run `50335195725`), and `negative-consumer-verify` (pre-v1 run `50187635405` and post-release fixture run `50337203046`) |
| Negative fixtures and independent verification failures | Branch runs validate the intended gates and artifacts; `negative-consumer-verify` retains `consumer-verify-results` |
| `multi-image` fixture | Deferred until platform artifact isolation lands |

## Related ADRs

- Local ADR-0001: one consumer root per branch in a dedicated fixtures repository
- Local ADR-0002: canonical fixtures pin `@v1`; self-test refs pin the ci-gates SHA
- Local ADR-0003: `fixtures.json` manifests expected jobs and negative-fixture intent
- Local ADR-0004: fixture branches consume the ci-gates baseline with a pinned wrapper and lockfile
- Local ADR-0005: pre-v1 SHA-pinned bootstrap fixture branches
- Local ADR-0006: quality-negative fixture branch protection
- `ci-gates` ADR-0014: fixture consumer repositories and self-test harness
- `ci-gates` ADR-0015: permission-profile entry workflows for reusable calls
