# PRD — `ci-gates-fixtures`: Public Fixture Consumers for `ci-gates`

| Field | Value |
|---|---|
| Status | Draft for review |
| Version | 1.1 |
| Date | 2026-12-16 |
| Target | `ci-gates-fixtures` v1 |
| How & Why (decisions) | [`.agent/decisions/`](../.agent/decisions/) · [`ci-gates` ADR-0014](https://github.com/richardmoalic/ci-gates/blob/main/.agent/decisions/0014-fixture-consumers-and-self-test.md) |

`ci-gates-fixtures` is the public consumer repository used by the `ci-gates`
self-test suite to exercise the full consumer contract end to end. Each fixture
is a complete consumer root on its own branch, so the platform is tested through
real cross-repository workflows, GitHub OIDC, GHCR, Sigstore, protected refs,
and independent consumer verification instead of only local mocks and static
checks.

## 1. Problem & Context

Unit tests with faked tools and local `act` runs cannot prove that a consumer
can call `ci-gates` from another repository and complete the release path.
Several failure modes only appear against real GitHub and registry services:

| Problem | Impact |
|---|---|
| Cross-repo `workflow_call` wiring is untested | Inputs, outputs, permissions, and reusable workflow refs can break silently. |
| Fixture subdirectories inside `ci-gates` would change the contract | Consumers would need a new `consumer_path` input instead of a root checkout. |
| Static `@v1` pins only test released code | Unmerged platform commits cannot be exercised before release. |
| Branch dispatch cannot exercise publication | `publish` requires a protected tag and writes a unique release tag. |
| Protected-ref behavior depends on repository rulesets | A private repository on GitHub Free evaluates `github.ref_protected` as false and skips attestation/promotion. |
| Overall workflow failure is an imprecise assertion | An upstream gate failure can mask a broken negative fixture or security gate. |
| Shared tool versions can drift per fixture | E2E results stop being reproducible across branches and architectures. |

The platform decisions live in the `ci-gates` ADR index; repository-local
decisions for layout, refs, the fixture manifest, and tooling live in the
[local ADR index](../.agent/decisions/README.md).

## 2. Goals & Success Metrics

### 2.1 Goals

| ID | Goal | Outcome |
|---|---|---|
| G1 | Authentic consumer shape | Every fixture branch is a complete root matching the public onboarding contract. |
| G2 | Live E2E on candidate commits | Self-test can exercise unmerged `ci-gates` commits through SHA-pinned ephemeral refs. |
| G3 | Precise negative-gate proof | Negative fixtures prove the intended gate fails after upstream stages pass. |
| G4 | Released-baseline compatibility | Canonical fixture branches validate the protected `@v1` baseline once released; SHA-pinned bootstrap fixture branches enable pre-v1 validation. |
| G5 | Reproducible tooling | Fixtures include the pinned baseline manifest, wrapper, and per-branch lockfile. |
| G6 | Independent verification coverage | Positive and negative fixtures exercise `consumer-verify.yml` against live releases. |
| G7 | Protected-ref fidelity | Wildcard rulesets cover canonical, ephemeral, and tag refs so signing and promotion run as in production. |

### 2.2 Success Measures

| Metric | Target |
|---|---|
| Planned fixture branches covered by `fixtures.json` | 100% |
| Expected job conclusions and artifacts asserted per fixture | 100% |
| Security gates weakened or bypassed for fixture runs | 0 |
| E2E tags reused or moved | 0 |
| Canonical and ephemeral refs outside active protection coverage | 0 |
| Fixture branches missing required consumer files (`ci.yml`, `mise.toml`, `mise.lock`, `bin/mise`) | 0 |
| Fixtures using floating platform refs or hardcoded platform tool versions | 0 |
| Fixtures requesting platform write scopes their topology does not use | 0 |

## 3. Functional Requirements

Priority: **M** = Must (v1) · **S** = Should (v1.x) · **C** = Could (future).

### 3.1 Repository Layout & Coordination

- **FL-1 (M).** `main` contains only repository metadata and coordination files:
  README, AGENTS, ADRs, `fixtures.json`, and repository tooling.
- **FL-2 (M).** `main` is never a runnable consumer and does not define
  `ci:build` or `ci:test`.
- **FL-3 (M).** Each fixture is a complete consumer root on its own branch named
  after the fixture ID.
- **FL-4 (M).** Fixtures are not stored as subdirectories; the platform
  contract is not extended with a `consumer_path` input for fixtures.
- **FL-5 (M).** A committed `fixtures.json` manifest is the source of truth for
  fixture IDs, branches, kind, status, expected jobs, verification outcome, and
  artifacts. Schema version 2 distinguishes `planned`, `bootstrap`, `active`,
  and `deferred` fixtures.
- **FL-6 (M).** The manifest schema is validated in `main` CI, including unique
  IDs/branches and exact expected pipeline job keys.
- **FL-7 (S).** Fixture metadata and branch conventions are documented in one
  place so new fixtures can be added without duplicating platform logic.

### 3.2 Fixture Coverage

- **FC-1 (M).** `app`: `pipeline-noncontainer.yml` passes quality,
  secret-scan, build, and scan with only `actions: read`, `contents: read`, and
  `security-events: write`; image, attest, verify, and publish are
  absent/skipped, and no `packages` or `id-token` permission is requested.
- **FC-2 (M).** `single-image`: build, image push, dual SBOM, scan, attest,
  in-run verify, digest promotion, and independent consumer verification succeed.
- **FC-3 (M).** `positive-vex`: a valid OpenVEX `not_affected` statement
  suppresses a known fixed HIGH/CRITICAL finding and appears in the scan summary.
- **FC-4 (M).** `negative-contract`: missing `ci:test` fails `quality` in
  `contract-check` with an explicit task error.
- **FC-5 (M).** `negative-pin`: a floating action ref, unpinned image, or floating
  `mise.toml` include fails `quality` in `pin-lint`.
- **FC-6 (M).** `negative-lock`: an out-of-sync `mise.toml`/`mise.lock` fails
  `quality` at `mise lock --check`.
- **FC-7 (M).** `negative-secret`: a synthetic leaked secret passes `quality`
  and fails `secret-scan` on full history and PR commit ranges.
- **FC-8 (M).** `negative-cve`: an unexempted HIGH/CRITICAL finding passes
  upstream stages and fails `scan`, retaining scan results and SARIF.
- **FC-9 (M).** `negative-vex`: invalid, expired, or non-matching VEX policy
  passes upstream stages and fails `scan` with an actionable error.
- **FC-10 (M).** `negative-consumer-verify`: mismatched verification inputs keep
  the pipeline green and fail `consumer-verify.yml` closed.
- **FC-11 (S).** A PR-triggered fixture flow exercises `BASE_SHA..HEAD_SHA`
  secret scanning and commit validation.
- **FC-12 (C).** `multi-image` fixture after the platform adds per-target
  artifact names and multi-target pipeline outputs.

### 3.3 Refs, Tags & Protection

- **RP-1 (M).** Canonical fixture branches pin the `ci-gates` baseline include
  and reusable workflows to `@v1`/`?ref=v1` once platform `v1` exists. Before
  v1, canonical-named bootstrap fixture branches pin the same full 40-character
  `ci-gates` commit SHA (ADR-0005).
- **RP-2 (M).** Ephemeral self-test branches use `e2e/<run-id>/<fixture>` and
  pin the full 40-character `ci-gates` commit SHA under test.
- **RP-3 (M).** Ephemeral branches use Conventional Commit messages so platform
  commit lint passes without weakening it.
- **RP-4 (M).** Each E2E release run uses a unique OCI-valid protected tag
  `<fixture>-e2e-<run-id>`; tags are write-once and never moved or reused.
- **RP-5 (M).** The repository is public and wildcard rulesets cover canonical
  fixture branches, `e2e/*`, and E2E tag patterns so `github.ref_protected` is
  true without per-run admin mutations.
- **RP-6 (M).** The `ci-gates` self-test uses a narrowly scoped credential for
  fixture dispatch only; fork PRs skip remote fixture dispatch.
- **RP-7 (M).** Before platform `v1`, canonical-named fixture branches may exist
  only as SHA-pinned bootstrap fixtures per ADR-0005. They are not the released
  compatibility baseline and must be promoted to `@v1`/`?ref=v1` by reviewed PR
  after release; bootstrap pins must not linger as active fixtures.

### 3.4 Execution & Assertions

- **EA-1 (M).** Self-test asserts exact per-job conclusions for every fixture
  against `fixtures.json`, not only the overall workflow conclusion.
- **EA-2 (M).** Negative fixtures must show every upstream job passing and only
  the intended gate failing.
- **EA-3 (M).** Positive fixtures must show all applicable jobs passing and
  skipped stages recorded as `skipped`.
- **EA-4 (M).** Required artifacts are asserted for each fixture, including
  scan, attestation, verification, publish, and consumer verification outputs.
- **EA-5 (M).** The harness fails on a missing branch, missing manifest entry,
  unprotected ref, skipped expected attestation/promotion, or missing artifact.
- **EA-6 (M).** `single-image` and `negative-consumer-verify` exercise
  `consumer-verify.yml` with positive and negative expectations.

### 3.5 Tooling & Repository Hygiene

- **TH-1 (M).** Every branch commits the same `bin/mise` wrapper as `ci-gates`;
  fixtures do not replace it with a floating download.
- **TH-2 (M).** `mise.toml` includes the `ci-gates` baseline manifest through a
  pinned `git::` ref; no platform tool versions are hardcoded in workflows.
- **TH-3 (M).** Each fixture branch commits its own `mise.lock` covering
  `linux-x64`, `linux-arm64`, `macos-x64`, and `macos-arm64`.
- **TH-4 (M).** Commits are Conventional Commits and signed.
- **TH-5 (M).** Actions are pinned to full commit SHAs; images use immutable
  digests; no `:latest` or unverified remote execution.
- **TH-6 (M).** Repository ADRs record layout, ref, manifest, and tooling
  decisions; branch task lists record in-progress work.
- **TH-7 (M).** Metadata CI validates the lockfile, manifest, spelling, and
  workflows without granting write permissions or using consumer secrets.
- **TH-8 (M).** No real secrets are committed; `negative-secret` uses a safe
  synthetic pattern flagged by `gitleaks` and compatible with GitHub Push
  Protection.

### 3.6 Security & Trust Boundary

- **ST-1 (M).** Fixture E2E must not weaken platform gates, pin policies,
  commit lint, or write-once release-tag rules.
- **ST-2 (M).** Consumer verification remains independent: it uses the pinned
  `ci-gates` toolchain and does not trust fixture tools or tasks.
- **ST-3 (M).** Fixture workflows request only the minimum permissions needed
  for their shape; non-container fixtures never grant registry write or OIDC.
- **ST-4 (M).** The fixtures repository contains no platform gate scripts and
  no production consumer secrets.
- **ST-5 (M).** The repository remains public with active rulesets so signing,
  verification, and promotion are never silently skipped.

## 4. Non-Goals / Out of Scope

- Implementing `ci-gates` platform workflows, scripts, or policy engines in this
  repository.
- Making `main` a consumer or adding fixture subdirectories.
- Merging this repository into a `ci-gates` monorepo for v1.
- Real pilot applications and onboarding time validation; pilots live in
  separate repositories.
- Production application release management and versioning.
- Supporting `multi-image` before the platform provides per-target artifacts
  and multi-target outputs.
- Bypassing or weakening rulesets to make a fixture run pass.

## 5. Acceptance Criteria

- [x] `main` contains README, AGENTS, ADRs, `fixtures.json`, pinned tooling, and
      a passing metadata CI workflow.
- [x] `main` has an active default-branch ruleset blocking deletion and force
      pushes, requiring signed commits, `quality`, and pull requests.
- [ ] Canonical fixture branches exist for the v1 fixture set and match
      `fixtures.json`.
- [x] Pre-v1 bootstrap fixture branches can exist under canonical names with
      full-SHA platform pins and `bootstrap` manifest status (ADR-0005).
- [x] Wildcard rulesets protect canonical branches, `e2e/*`, and E2E tag patterns.
- [ ] The `ci-gates` self-test dispatches canonical and SHA-pinned ephemeral
      fixtures, pushes unique protected E2E tags, and asserts exact jobs and
      artifacts.
- [ ] `single-image` completes the full build-to-independent-verification path.
- [ ] Positive and negative fixtures prove both passing and failing verdicts,
      including VEX, secret scan, vulnerability scan, and consumer verification.
- [ ] No fixture or self-test path weakens a platform gate.

## Related Documents

- [`README.md`](../README.md) — repository overview and fixture table
- [`AGENTS.md`](../AGENTS.md) — repository rules and commands
- [`docs/README.md`](README.md) — documentation index
- [`architecture.md`](architecture.md) — repository model, execution flow, and protection
- [`testing.md`](testing.md) — fixture matrix, assertions, and execution rules
- [`security.md`](security.md) — trust model, controls, and credential scope
- [`technical-traps.md`](technical-traps.md) — known failure modes and fixes
- [`delivery-and-acceptance.md`](delivery-and-acceptance.md) — milestones and Definition of Done
- [`.agent/decisions/`](../.agent/decisions/README.md) — local ADRs
- [`fixtures.json`](../fixtures.json) — machine-readable fixture manifest
- [`ci-gates` ADR-0014](https://github.com/richardmoalic/ci-gates/blob/main/.agent/decisions/0014-fixture-consumers-and-self-test.md) — fixture and self-test architecture
- [`ci-gates` ADR-0015](https://github.com/richardmoalic/ci-gates/blob/main/.agent/decisions/0015-permission-profile-entry-workflows.md) — permission-profile entry workflows
- [`ci-gates` testing strategy](https://github.com/richardmoalic/ci-gates/blob/main/docs/testing.md) — fixture matrix and execution rules
- [`ci-gates` onboarding contract](https://github.com/richardmoalic/ci-gates/blob/main/docs/onboarding.md) — consumer contract
