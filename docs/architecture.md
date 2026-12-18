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
| `main` | Repository metadata and fixture manifest | Full `ci-gates` SHA while no `v1` exists |
| Canonical fixture branch (`app`, `single-image`, `positive-vex`, `negative-*`) | Long-lived compatibility fixture | `?ref=v1` and `@v1` once platform `v1` exists; full 40-character SHA while marked `bootstrap` |
| `e2e/<run-id>/<fixture>` | Ephemeral candidate-commit test ref | Full 40-character `ci-gates` SHA |
| `<fixture>-e2e-<run-id>` | Unique protected tag for publish and verification E2E | Full SHA branch content |

Before platform `v1`, fixture branches may exist under their final canonical
names as SHA-pinned bootstrap fixtures (ADR-0005). They pin the baseline
include and reusable workflows to a full 40-character `ci-gates` commit SHA,
are protected by the fixture-branch rulesets (ADR-0006), and are marked
`bootstrap` in `fixtures.json`. They are not the released compatibility
baseline. After `v1`, promotion pull requests update them to `@v1`/`?ref=v1`,
regenerate `mise.lock`, run the full pipeline, and mark them `active`.

The bootstrap metadata branch and all ten canonical bootstrap fixture branches
currently pin platform commit `bb3bdef4ba96c8da9f72c3ea0baa3f86a5ff5db8`:
`app` calls `pipeline-noncontainer.yml`, while container fixtures call
`pipeline.yml` and optionally `consumer-verify.yml`.

## 3. Execution flow

The `ci-gates` `self-test` harness is planned. When implemented, it will:

1. Read `fixtures.json` on `ci-gates-fixtures` `main`.
2. Dispatch a canonical branch or create an ephemeral
   `e2e/<run-id>/<fixture>` branch rewritten to the candidate `ci-gates` SHA.
3. For image fixtures, push a unique protected tag `<fixture>-e2e-<run-id>`.
4. Wait for the fixture workflow and record per-job conclusions and artifacts.
5. Optionally call `consumer-verify.yml` and assert positive or negative results.
6. Assert exact expectations from `fixtures.json`, then clean up ephemeral refs.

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
  absent container-only jobs as `skipped`. Its bootstrap PR, protected-branch
  run `50043468279`, and final cleaned protected-branch run `50044079777` all
  passed quality, secret-scan, build, and scan.
- `single-image` calls `pipeline.yml` and runs the full container path on a
  protected tag, then calls `consumer-verify.yml` from the same fixture workflow.
  Its bootstrap protected-branch run `49828095745` and final cleaned
  protected-branch run `50044164096` both passed quality, secret-scan, build,
  image, scan, attest, and verify (publish and independent verification skipped
  on branch push); tag publication and independent verification remain
  pending.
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
SHA; `active` means the canonical `@v1` baseline after promotion (ADR-0005).

`multi-image` is intentionally absent until `ci-gates` supports per-target
artifact names and multi-target pipeline outputs (ADR-0001).

## 5. Refs and repository protection

Local ADR-0002 defines the ref and protection model:

- Canonical fixtures pin `@v1`/`?ref=v1` once platform `v1` exists.
- Pre-v1 bootstrap fixtures keep canonical branch names but pin a full
  40-character `ci-gates` SHA and are marked `bootstrap` (ADR-0005).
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
`.github/workflows/ci.yml`, plus metadata read. Fork PRs to `ci-gates` skip
remote fixture dispatch and remain gated by platform self-CI.

## 6. Tooling and metadata CI

- `bin/mise` is the same pinned wrapper used by `ci-gates`; fixture branches
  inherit it and must not replace it with a floating download.
- `mise.toml` includes the `ci-gates` baseline manifest through a pinned
  `git::` reference. The metadata branch and pre-v1 bootstrap fixture branches
  pin a full SHA while no `v1` tag exists; canonical fixture branches pin
  `?ref=v1` after release.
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
| Canonical fixture branches | All ten canonical branches are live as pre-v1 SHA-pinned bootstrap roots at `bb3bdef4`; `app`, `single-image`, and the eight new fixtures were validated live; promote to `@v1`/`?ref=v1` after platform `v1` |
| Wildcard rulesets for fixture branches, `e2e/*`, and E2E tags | Implemented; `fixture-branches-ruleset` (`29696605`) requires `ci / quality / quality`; `quality-negative-fixture-branches-ruleset` (`29859092`) keeps integrity rules and omits the passing check; `e2e/*` and tag rulesets active |
| `ci-gates` `self-test` harness integration | Planned in `ci-gates` |
| Live protected-tag E2E | Validated on `single-image` (all pipeline stages through publish plus independent `verify`; run `50190151125`, five artifacts), `positive-vex` (full pipeline including publish; `50187635427`), and `negative-consumer-verify` (pipeline passes, independent verify fails; `50187635405`) |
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
