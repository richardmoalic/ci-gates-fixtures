# Known Technical Traps

Pitfalls specific to the fixture repository. Each entry gives the symptom, the
cause, and the fix. Fixes must preserve gate verdicts; never weaken a gate or
ruleset to work around a trap.

## 1. Fixture subdirectories break the consumer root contract

- **Symptom:** the platform pipeline cannot find `mise.toml`, `bin/mise`, or
  consumer tasks, or a new `consumer_path` input is proposed.
- **Cause:** multiple fixtures were placed in subdirectories of one checkout,
  but `ci-gates` expects a consumer repository at the checkout root.
- **Fix:** keep one fixture per branch as a complete root. Do not add
  `consumer_path` for fixtures. See local ADR-0001.

## 2. `workflow_dispatch` cannot exercise publication or PR-range checks

- **Symptom:** a manually dispatched fixture passes, but `publish` skips and
  PR-range `secret-scan`/`commit-lint` paths are never tested.
- **Cause:** `workflow_dispatch` runs on a branch ref. `publish` requires a
  protected tag, and PR-range scanning requires pull-request base/head SHAs.
- **Fix:** use protected tags for publication E2E and include at least one
  PR-triggered fixture flow. Do not treat a branch dispatch pass as release
  proof.

## 3. Fixed E2E tags fail write-once publication

- **Symptom:** the second E2E run fails in `publish` even though the first run
  passed.
- **Cause:** the fixture reuses a fixed tag such as `single-image-v1.0.0`, and
  `publish` enforces write-once release tags.
- **Fix:** push a fresh protected tag `<fixture>-e2e-<run-id>` per run. Never
  move or delete a published tag to make a rerun pass.

## 4. A static `@v1` pin tests released code, not the candidate commit

- **Symptom:** a `ci-gates` PR changes gate behavior, but fixture E2E still runs
  the old released workflow and passes.
- **Cause:** fixtures are pinned only to `@v1`.
- **Fix:** canonical branches pin `@v1` for compatibility; self-test creates
  ephemeral `e2e/<run-id>/<fixture>` branches rewritten to the full 40-character
  `ci-gates` commit SHA under test.

## 5. Private repository makes `github.ref_protected` false on GitHub Free

- **Symptom:** fixture workflows run, but `attest`, `verify`, and `publish` skip
  silently.
- **Cause:** on GitHub Free, rulesets do not apply to private repositories, so
  `github.ref_protected` is false.
- **Fix:** keep `ci-gates-fixtures` public (or use a plan supporting private
  rulesets). Assert that protected stages actually ran; do not accept a skipped
  attestation as success.

## 6. Upstream failure masks a broken negative gate

- **Symptom:** `negative-cve` or `negative-secret` reports "failed" as expected,
  but the failure came from `quality` or commit lint before reaching the target
  gate.
- **Cause:** only the overall workflow conclusion is checked.
- **Fix:** assert exact per-job conclusions from `fixtures.json`. Upstream jobs
  must pass; only the intended gate may fail.

## 7. Push protection blocks the synthetic secret fixture

- **Symptom:** pushing the `negative-secret` branch is rejected before CI runs.
- **Cause:** GitHub Push Protection detects the synthetic pattern as a secret.
- **Fix:** use an approved synthetic test pattern or configure push-protection
  handling for this public test repository. Never disable platform secret
  scanning or weaken `gitleaks`.

## 8. Fork PRs cannot dispatch fixture E2E

- **Symptom:** a fork PR to `ci-gates` cannot trigger fixture branches or push
  ephemeral refs.
- **Cause:** fork PR tokens cannot receive the write credential needed for
  fixture dispatch.
- **Fix:** skip remote fixture dispatch for fork PRs and rely on platform
  self-CI. Run live fixture E2E from trusted PRs, protected branches, and
  release candidates only.

## 9. GHCR package namespace collisions

- **Symptom:** one fixture overwrites or conflicts with another fixture's image
  package or tag.
- **Cause:** multiple fixtures use the same `image_name` or E2E tag pattern.
- **Fix:** give each image fixture a unique `image_name` and a unique E2E tag
  `<fixture>-e2e-<run-id>`. Do not share mutable tags across fixtures.

## 10. Multi-image artifacts and outputs collide

- **Symptom:** matrix image legs cancel each other, overwrite artifacts, or
  produce ambiguous pipeline outputs.
- **Cause:** pipeline concurrency is scoped by image name/target, but stage
  artifact names and scalar outputs are single-target.
- **Fix:** keep `multi-image` deferred until `ci-gates` provides per-target
  artifact names and multi-target outputs. Do not add a workaround fixture that
  hides the missing platform capability.

## 11. `main` accidentally becomes a consumer

- **Symptom:** metadata branch runs consumer build/publish behavior or a fixture
  pin is changed on `main`.
- **Cause:** `ci:build`/`ci:test` tasks or image inputs were added to `main`.
- **Fix:** keep `main` metadata-only. Fixture tasks, runtimes, Dockerfiles, and
  VEX policies belong on fixture branches. See local ADR-0001.

## 12. Manifest drift from fixture branches

- **Symptom:** harness references a missing branch, or a fixture branch is
  untested because it is absent from `fixtures.json`.
- **Cause:** manifest updates and branch creation happen in separate changes
  without validation.
- **Fix:** review `fixtures.json` with fixture changes; `fixtures:check`
  validates schema locally, and the self-test must fail on missing branches,
  missing manifest entries, or unexpected status values.

## 13. Protection ruleset gaps on `e2e/*` or tags

- **Symptom:** `main` is protected, but ephemeral fixtures or E2E tags are not,
  so signing and promotion skip.
- **Cause:** only the default-branch ruleset was configured.
- **Fix:** add wildcard rulesets for canonical fixture branches, `e2e/*`, and
  `<fixture>-e2e-*` tags before live E2E. Verify protection explicitly in the
  harness.

## 14. Invalid E2E tag names

- **Symptom:** the release tag is rejected during `publish` or image handling.
- **Cause:** the tag contains `/` or other characters invalid in OCI tags.
- **Fix:** use `<fixture>-e2e-<run-id>` with only letters, digits, `.`, `_`, and
  `-`. Do not use branch-style paths as release tags.

## 15. Pinning `?ref=v1` before platform `v1` exists

- **Symptom:** `./bin/mise lock` or fixture workflows fail because `v1` does not
  resolve.
- **Cause:** canonical fixture branches were copied before the platform released
  `v1`.
- **Fix:** metadata uses a full `ci-gates` SHA while no `v1` tag exists.
  Canonical fixture branches switch to `?ref=v1`/`@v1` after the platform
  release; ephemeral branches always pin a full SHA.

## 16. Fixture branch drift from shared conventions

- **Symptom:** a fixture branch keeps an old wrapper, stale lockfile schema, or
  old docs after `main` changes.
- **Cause:** fixture branches are long-lived and do not automatically inherit
  `main` updates.
- **Fix:** apply shared convention updates deliberately to fixture branches,
  regenerate each `mise.lock`, and let self-test verify the branch under the
  current platform commit.

## 17. Fixture ruleset watches the metadata `quality` check

- **Symptom:** a fixture PR shows `ci / quality / quality` passing, but the
  branch ruleset still blocks merge because required `quality` is missing.
- **Cause:** `main` metadata CI reports a check named `quality`, while a
  consumer workflow named `ci` reports `ci / quality / quality`. The fixture
  ruleset must require the consumer check context.
- **Fix:** keep `quality` required on `main` and require
  `ci / quality / quality` on `fixture-branches-ruleset`. Do not add a fake
  metadata check to fixture branches to satisfy the wrong context. The three
  intentionally quality-failing branches use the separate zero-bypass
  companion ruleset that omits only that required check (ADR-0006).

## 18. Non-container callers fail at startup on container permissions

- **Symptom:** a fixture with only `actions: read`, `contents: read`, and
  `security-events: write` fails with `startup_failure` before any job starts.
- **Cause:** GitHub validates every nested reusable-workflow job permission
  against the caller job at startup, even for jobs guarded by `if:`. The
  container entry and its scan stage request `packages` and `id-token` scopes.
- **Fix:** non-container fixtures call `pipeline-noncontainer.yml` and
  `scan-noncontainer.yml` (platform ADR-0015). Never grant unused registry or
  OIDC scopes to make startup validation pass.

## 19. Syft source scans reject leading-dot exclusion patterns

- **Symptom:** `app` reaches `scan`, then fails with `syft failed to generate
  SPDX and CycloneDX SBOMs`; the container scan path passes.
- **Cause:** Syft 1.57 requires exclusion patterns to start with `./`, `*/`, or
  `**/`; `.git/**` and `.ci-gates/**` are rejected before SBOM generation.
- **Fix:** pin a `ci-gates` commit with `**/.git/**` and `**/.ci-gates/**`
  exclusions (platform trap #37). Do not remove exclusions, which would leak
  `.git` or the staged platform checkout into SBOMs.

## 20. Bootstrap scaffolding left on a fixture branch

- **Symptom:** a fixture branch carries `fixtures.json`, `_typos.toml`, or
  metadata-only `lint:*`/`fixtures:check` tasks that belong on `main`.
- **Cause:** temporary scaffolding was copied into the bootstrap branch to get
  an early PR through branch rulesets.
- **Fix:** after bootstrap validation, remove the scaffolding in a reviewed PR
  and keep only the consumer root (`ci.yml`, `mise.toml`, `mise.lock`,
  `bin/mise`, source, and optional image/VEX files). Keep the manifest and
  metadata linting on `main`.

## 21. A synthetic secret on one branch fails unrelated fixture branches

- **Symptom:** after adding `negative-secret`, `secret-scan` fails on
  `positive-vex`, `negative-cve`, and other branches in the same repository,
  even though their checked-out histories do not contain the secret.
- **Cause:** `actions/checkout` with `fetch-depth: 0` fetches every branch in
  the repository, and a bare `gitleaks git` history scan walks every ref in the
  clone. The intentional secret commit is reachable from `negative-secret`, so
  every branch scan sees it.
- **Fix:** platform commit `bb3bdef4` scopes bare full-history scans to
  `--log-opts=HEAD` (platform trap #41); PR runs keep explicit
  `BASE_SHA..HEAD_SHA` ranges. Keep every canonical fixture branch pinned to
  the fixed platform commit; do not exempt the synthetic secret from
  `gitleaks` or weaken the scan.

## 22. Pull-request fixture branches conflict with metadata `main`

- **Symptom:** a self-test PR for `app` or another non-container fixture has no
  `pull_request` workflow run, and GitHub reports the PR as `CONFLICTING`.
- **Cause:** the ephemeral branch was created from the canonical fixture branch,
  which diverged from metadata `main`; both own `.github/workflows/ci.yml` with
  different contents, so the PR cannot be merged. GitHub suppresses
  `pull_request` workflow runs while a merge conflict exists.
- **Fix:** create PR-triggered ephemeral branches from metadata `main`, overlay
  the fixture root tree, rewrite the candidate pins, and commit once. Keep
  normal branch protection; do not use `pull_request_target` or disable checks
  to force a run.

## Related documents

- [`architecture.md`](architecture.md)
- [`testing.md`](testing.md)
- [`security.md`](security.md)
- [`delivery-and-acceptance.md`](delivery-and-acceptance.md)
- [`ci-gates` technical traps](https://github.com/richardmoalic/ci-gates/blob/main/docs/technical-traps.md)
