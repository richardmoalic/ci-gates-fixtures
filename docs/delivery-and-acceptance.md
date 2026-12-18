# Delivery Milestones & Acceptance

Delivery tracking for `ci-gates-fixtures`. [`PRD.md`](PRD.md) states **what**
and **why**; this document tracks **when** and **done**. Architecture decisions
live in [`.agent/decisions/`](../.agent/decisions/README.md).

## 1. Delivery Milestones

| Milestone | Scope | Key Deliverables | Exit Criteria |
|---|---|---|---|
| M0 — Metadata & Tooling Bootstrap | Repository foundation | ADRs, README, AGENTS, PRD, `fixtures.json`, pinned `bin/mise`, baseline include, four-platform `mise.lock`, metadata CI | Metadata PR merged; local and CI validation pass. |
| M1 — Repository Protection | Refs and trust boundary | Default-branch ruleset; wildcard rulesets for canonical branches, `e2e/*`, and E2E tags; credential scope | `main` blocks deletion, force push, and unsigned/unchecked merges; fixture refs are protected before E2E. |
| M2 — Canonical Fixture Branches | Fixture consumers | `app`, `single-image`, `positive-vex`, and all `negative-*` branches, each a complete consumer root | Branch matrix matches `fixtures.json`; pre-v1 bootstrap branches pin full SHA, canonical branches pin `@v1`/`?ref=v1` once platform `v1` exists (ADR-0005). |
| M3 — Self-Test Integration | Harness in `ci-gates` | Fixture dispatch, ephemeral SHA-pinned branches, unique protected tags, exact per-job/artifact assertions | `ci-gates` PR and release-candidate self-test runs exercise fixtures and fail on assertion drift. |
| M4 — Live E2E Validation | Release path | Full `single-image` protected-tag flow, positive/negative consumer verification, PR-range fixture flow, portability matrix | Digest promotion and independent verification succeed repeatedly; negative checks fail for the intended reasons. |

## 2. Current Status

| Area | Status | Notes |
|---|---|---|
| `main` metadata: README, AGENTS, PRD, docs, ADRs | Done | Merged in #1 and #2 plus project docs follow-up |
| `fixtures.json` manifest (10 fixtures) | Done for schema v2 | All ten fixtures are `bootstrap`; branches exist and match the manifest |
| Pinned `bin/mise`, baseline include, `mise.lock` | Done | 21 tools, 84 platform entries; `main` and all canonical bootstrap branches pin `ci-gates` `bb3bdef4` while no `v1` tag exists |
| Metadata CI (`quality`) | Done | Lock check, manifest check, spell check, actionlint |
| `main` default-branch ruleset | Done | Deletion/non-fast-forward blocked, signed commits, strict `quality`, PR rule, no bypass |
| Wildcard fixture/tag rulesets | Done | Active rulesets for quality-passing fixture branches (`29696605`), quality-negative companion (`29859092`), `e2e/*` (`29696604`), and `*-e2e-*` tags (`29696603`); no bypass actors |
| Canonical fixture branches | In progress | All ten pre-v1 SHA-pinned bootstrap roots are live at `bb3bdef4`; branch runs validate positive and intended-negative jobs; promote to `@v1` after platform `v1` |
| `ci-gates` `self-test` harness | Planned | External platform work |
| Live protected-tag E2E and consumer verification | Done | `single-image` run `50190151125` passed quality through publish plus independent `verify` with all five artifacts; `positive-vex` run `50187635427` passed quality through publish and retained its four artifacts; `negative-consumer-verify` run `50187635405` passed the pipeline and failed independent `verify` with `consumer-verify-results` |
| `linux-x64` / `linux-arm64` execution matrix | Planned | Lockfile covers both architectures |
| `multi-image` fixture | Deferred | Until platform supports per-target artifacts and multi-target outputs |

## 3. Fixture Repository Definition of Done

- [x] `main` contains README, AGENTS, ADRs, PRD, project docs, `fixtures.json`,
      pinned tooling, and passing metadata CI.
- [x] `main` has an active default-branch ruleset blocking deletion and force
      pushes, requiring signed commits, `quality`, and pull requests.
- [x] Metadata validation checks manifest schema, lockfile sync, spelling, and
      workflows.
- [x] Canonical fixture branches exist for the v1 fixture set and match
      `fixtures.json` as pre-v1 bootstrap branches pinned to platform
      `bb3bdef4` (promotion to `@v1` remains pending the platform release).
- [x] Wildcard rulesets protect canonical branches, `e2e/*`, and E2E tag
      patterns, including the zero-bypass quality-negative companion.
- [ ] `ci-gates` self-test dispatches fixtures, creates unique protected E2E
      tags, and asserts exact per-job conclusions and artifacts.
- [x] Every fixture that exercises the protected-tag release path completes it
      with the expected independent consumer-verify outcome. `single-image`
      run `50190151125`, `positive-vex` run `50187635427`, and
      `negative-consumer-verify` run `50187635405` are validated; branch-only
      fixtures are validated on their expected triggers.
- [x] Every negative fixture fails in the intended gate after upstream jobs
      pass, and negative consumer verification retains its failure artifact.
- [x] A PR-triggered fixture run exercises `BASE_SHA..HEAD_SHA` scanning and
      commit validation (bootstrap and pin-update PRs; see fixture PR history).
- [ ] Clean and warm `linux-x64`/`linux-arm64` fixture runs produce consistent
      results.
- [ ] No fixture or self-test path weakens a platform gate or ruleset.

## 4. Core Validation Scenarios

| Scenario | Fixture | Trigger | Expected Outcome |
|---|---|---|---|
| Non-container app | `app` | Protected branch / PR | `pipeline-noncontainer.yml` passes quality, secret-scan, build, scan; image, attest, verify, publish are absent/skipped; caller grants only actions/contents/security-events |
| Full single image | `single-image` | Protected tag `<fixture>-e2e-<run-id>` | Build, image, SBOM/scan, attest, verify, publish digest, independent verify succeed |
| Positive VEX | `positive-vex` | Protected tag or branch | Valid `not_affected` statement suppresses the known finding and is summarized |
| Missing required task | `negative-contract` | Branch dispatch | `quality` fails in `contract-check` with explicit task name; later jobs skip |
| Floating pin | `negative-pin` | Branch dispatch | `quality` fails in `pin-lint`; later jobs skip |
| Lockfile drift | `negative-lock` | Branch dispatch | `quality` fails at `mise lock --check`; later jobs skip |
| Synthetic secret | `negative-secret` | Branch + PR flow | `quality` passes; `secret-scan` fails on full history and PR range |
| Unexempted CVE | `negative-cve` | Protected branch | Upstream jobs pass; `scan` fails and retains scan results/SARIF |
| Invalid VEX | `negative-vex` | Protected branch | Upstream jobs pass; `scan` fails with actionable error |
| Bad verification inputs | `negative-consumer-verify` | Protected tag | Pipeline passes; `consumer-verify.yml` fails closed |
| Candidate commit E2E | Any fixture | `e2e/<run-id>/<fixture>` with full SHA | Fixture executes the candidate platform commit, not released `@v1` |
| Repeated release E2E | `single-image` | New unique protected tag each run | Publication succeeds without moving or reusing an existing tag |
| Fork PR to `ci-gates` | N/A | Fork pull request | Remote fixture dispatch is skipped; platform self-CI remains the gate |

## 5. Release Readiness

Before declaring fixture support ready for `ci-gates` v1 validation:

- [x] `ci-gates-fixtures` has active wildcard rulesets for all fixture refs and
      E2E tags.
- [x] `single-image` has passed the full live release path at least once on a
      protected tag using a real protected `ci-gates` ref (`50190151125`).
- [ ] A candidate SHA branch has passed E2E, proving unmerged platform commits
      are testable.
- [ ] Positive and negative consumer verification outcomes are asserted.
- [ ] All negative fixtures prove the correct failing gate, not an upstream
      configuration error.
- [ ] Self-test failures report fixture, job, expected result, and actual result.
- [ ] Ephemeral branches and tags can be cleaned up without deleting canonical
      refs or rewriting published tags.

## Related documents

- [`PRD.md`](PRD.md)
- [`architecture.md`](architecture.md)
- [`testing.md`](testing.md)
- [`security.md`](security.md)
- [`technical-traps.md`](technical-traps.md)
- `ci-gates` ADR-0014
- `ci-gates` ADR-0015 (permission-profile entry workflows)
