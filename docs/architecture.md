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
  .github/workflows/ci.yml   # thin caller for ci-gates pipeline.yml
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
| Canonical fixture branch (`app`, `single-image`, `positive-vex`, `negative-*`) | Long-lived compatibility fixture | `?ref=v1` and `@v1` once platform `v1` exists |
| `e2e/<run-id>/<fixture>` | Ephemeral candidate-commit test ref | Full 40-character `ci-gates` SHA |
| `<fixture>-e2e-<run-id>` | Unique protected tag for publish and verification E2E | Full SHA branch content |

Canonical fixture branches are not created as mutable stand-ins for a missing
platform release. The bootstrap metadata branch pins the current `ci-gates`
commit SHA (`4caf029af612f6ead0ebe50a06b391dafc6c7817`) so its metadata CI is
reproducible today.

## 3. Execution flow

The `ci-gates` `self-test` harness is planned. When implemented, it will:

1. Read `fixtures.json` on `ci-gates-fixtures` `main`.
2. Dispatch a canonical branch or create an ephemeral
   `e2e/<run-id>/<fixture>` branch rewritten to the candidate `ci-gates` SHA.
3. For image fixtures, push a unique protected tag `<fixture>-e2e-<run-id>`.
4. Wait for the fixture workflow and record per-job conclusions and artifacts.
5. Optionally call `consumer-verify.yml` and assert positive or negative results.
6. Assert exact expectations from `fixtures.json`, then clean up ephemeral refs.

The fixture branch pipeline is the platform consumer pipeline:

```text
quality -> secret-scan -> build -> image -> scan -> attest -> verify -> publish
```

- `app` leaves `image_name` empty, so `image`, `attest`, `verify`, and `publish`
  skip cleanly.
- `single-image` runs the full container path on a protected tag and then calls
  `consumer-verify.yml` from the same fixture workflow.
- Negative fixtures expect the intended gate to fail after all upstream stages
  pass.
- `negative-consumer-verify` keeps the pipeline green and expects independent
  verification to fail closed.

`publish` only runs on protected Git tags. Branch dispatch can exercise
`attest` and `verify` on protected branches, but not `publish`; the self-test
must use a protected tag for release promotion and independent verification.

## 4. Manifest model

`fixtures.json` on `main` uses schema version 1. Each fixture records:

- `id` and `branch` — unique fixture name and canonical branch;
- `status` — `planned`, `active`, or `deferred`;
- `kind` — `positive`, `negative`, or `verification`;
- `has_image` — whether the fixture builds a container image;
- `expected_failure` — expected failing job, or `null`;
- `expected_jobs` — exact conclusions for `quality`, `secret-scan`, `build`,
  `image`, `scan`, `attest`, `verify`, and `publish`;
- `expected_consumer_verify` — `success`, `failure`, or `not_run`;
- `expected_artifacts` — artifacts the acceptance run must preserve.

The metadata CI task `fixtures:check` validates schema version, unique IDs and
branches, allowed status/kind values, exact pipeline job keys and conclusions,
consumer verification values, and artifact array shape. The `ci-gates`
self-test must still fail when a manifest entry references a missing branch or
a fixture branch is missing from the manifest.

`multi-image` is intentionally absent until `ci-gates` supports per-target
artifact names and multi-target pipeline outputs (ADR-0001).

## 5. Refs and repository protection

Local ADR-0002 defines the ref and protection model:

- Canonical fixtures pin `@v1`/`?ref=v1` once platform `v1` exists.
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

Three active wildcard rulesets cover fixture refs with no bypass actors:

- `fixture-branches-ruleset` (`29696605`, branches) covers `app`,
  `single-image`, `positive-vex`, and `negative-*`. It blocks deletion and
  non-fast-forward pushes, requires signed commits, requires a pull request with
  only `squash` and `rebase` merge methods, and requires strict `quality` before
  merge.
- `e2e-branches-ruleset` (`29696604`, branches) covers `e2e/*` and nested
  `e2e/<run-id>/<fixture>` refs. It blocks non-fast-forward pushes; deletion
  stays allowed so the self-test can clean up ephemeral branches. It does not
  require signatures, pull requests, or status checks because the harness
  pushes ephemeral branches directly and they are never merged.
- `e2e-tags-ruleset` (`29696603`, tags) covers `*-e2e-*`. It blocks tag deletion
  and non-fast-forward updates so E2E release tags stay write-once.

`gh ruleset check` was used to confirm that `app`, `single-image`,
`negative-consumer-verify`, and `e2e/20261216-abc/single-image` resolve to the
expected active rules.

The `ci-gates` self-test credential is scoped to this repository only:
`contents: write` and `pull_requests: write` to create ephemeral branches and
PR-triggered checks, plus `actions: read` to observe runs. Fork PRs to
`ci-gates` skip remote fixture dispatch and remain gated by platform self-CI.

## 6. Tooling and metadata CI

- `bin/mise` is the same pinned wrapper used by `ci-gates`; fixture branches
  inherit it and must not replace it with a floating download.
- `mise.toml` includes the `ci-gates` baseline manifest through a pinned
  `git::` reference. The metadata branch pins a full SHA while no `v1` tag
  exists; canonical fixture branches pin `?ref=v1` after release.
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
| `fixtures.json` manifest and metadata validation | Implemented for planned fixtures |
| Pinned `bin/mise`, baseline include, four-platform `mise.lock` | Implemented |
| Metadata CI (`quality`) | Implemented and passing |
| Default-branch ruleset on `main` | Implemented |
| Canonical fixture branches | Planned; wait for platform `v1` |
| Wildcard rulesets for fixture branches, `e2e/*`, and E2E tags | Implemented |
| `ci-gates` `self-test` harness integration | Planned in `ci-gates` |
| Live `single-image` protected-tag E2E | Planned |
| Negative fixtures and independent verification failures | Planned |
| `multi-image` fixture | Deferred until platform artifact isolation lands |

## Related ADRs

- Local ADR-0001: one consumer root per branch in a dedicated fixtures repository
- Local ADR-0002: canonical fixtures pin `@v1`; self-test refs pin the ci-gates SHA
- Local ADR-0003: `fixtures.json` manifests expected jobs and negative-fixture intent
- Local ADR-0004: fixture branches consume the ci-gates baseline with a pinned wrapper and lockfile
- `ci-gates` ADR-0014: fixture consumer repositories and self-test harness
