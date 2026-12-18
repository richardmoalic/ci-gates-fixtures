# Security Requirements & Trust Model

Security requirements for `ci-gates-fixtures`. This expands the rules in
[`AGENTS.md`](../AGENTS.md) and maps them to the requirements in
[`PRD.md`](PRD.md). Authoritative decisions are in
[`.agent/decisions/`](../.agent/decisions/README.md) and `ci-gates` ADR-0014.

## 1. Trust model

The fixtures repository is public test infrastructure. It does not create a
second platform trust boundary, and it must preserve the platform's two trust
levels:

| Level | Who verifies | What it proves | Strength |
|---|---|---|---|
| In-run smoke verification (`verify` stage) | The fixture pipeline | A signature and attestation were just produced and are readable | Smoke test only |
| Independent consumer verification (`consumer-verify.yml`) | The fixture workflow using the pinned platform toolchain | The released digest matches the expected source, builder, identity, and tag | Real trust path |

Fixture tasks, fixture tools, and fixture lockfiles must not influence
independent verification. Fixtures must not weaken gates, pin policies, commit
lint, or write-once tag rules.

## 2. Assets and threats

| Asset | Threat (STRIDE) | Control |
|---|---|---|
| `main` branch and manifest | Tampering / deletion | Active `main-ruleset`: no force push, no deletion, signed commits, PR + `quality`, no bypass |
| Fixture and E2E refs | Tampering / spoofing | Active wildcard rulesets: quality-passing fixture branches require PR/signed/`ci / quality / quality`; quality-negative fixtures require PR/signed without the passing check; `e2e/*` blocks force push; `*-e2e-*` tags block deletion/update |
| Platform baseline and tooling | Tampering | Pinned `git::` include, committed `bin/mise`, four-platform `mise.lock`, no hardcoded tools |
| Fixture workflow definitions | Tampering | SHA-pinned actions, digest-pinned images, platform `pin-lint` |
| Self-test dispatch credential | Elevation / disclosure | Repository-scoped credential with minimum scopes; fork PRs skip remote dispatch |
| Synthetic secret fixture | Information disclosure | Safe synthetic pattern flagged by `gitleaks`; push-protection handling; no real secrets |
| GHCR packages | Collision / overwrite | Unique fixture image names and unique E2E tags; write-once publish rules |
| Verification verdict | Repudiation | Separate consumer verification using pinned platform toolchain; exact manifest assertions |

## 3. Required controls

### 3.1 Least privilege

- Metadata workflow root declares `permissions: {}`.
- The metadata job grants only `contents: read`.
- `actions/checkout` uses `persist-credentials: false`.
- Jobs set `timeout-minutes`; PR concurrency cancels superseded runs.
- Non-container fixtures call `pipeline-noncontainer.yml` and grant only
  `actions: read`, `contents: read`, and `security-events: write`; they never
  grant `packages` or `id-token` permissions.
- Container fixtures call `pipeline.yml` and grant only the permissions required
  by the platform contract for their release path (`packages: write` and
  `id-token: write` in the caller job).
- GitHub validates reusable-workflow permissions against the caller job at
  startup, even for skipped jobs. Do not add container stages to the
  non-container entry path or grant unused write scopes to satisfy startup
  validation (platform ADR-0015).

### 3.2 Repository protection

The repository is public so GitHub rulesets evaluate `github.ref_protected` as
true on covered refs.

The active `main-ruleset` (`29690451`) enforces:

- deletion blocked;
- force push / non-fast-forward blocked;
- signed commits required;
- strict required status check `quality`;
- pull request required, with only `squash` and `rebase` allowed;
- zero bypass actors.

Active wildcard rulesets cover fixture refs, all with zero bypass actors:

- `fixture-branches-ruleset` (`29696605`) protects `app`, `single-image`,
  `positive-vex`, `negative-secret`, `negative-cve`, `negative-vex`, and
  `negative-consumer-verify` branches (the `negative-*` include pattern minus
  the three quality-negative exclusions) with deletion and force-push blocks,
  required signed commits, required pull requests restricted to `squash` and
  `rebase`, and strict required consumer check `ci / quality / quality`. The
  metadata `main` ruleset separately requires `quality`.
- `quality-negative-fixture-branches-ruleset` (`29859092`) protects
  `negative-contract`, `negative-pin`, and `negative-lock` with deletion and
  force-push blocks, required signed commits, and required pull requests
  restricted to `squash` and `rebase`, with zero bypass actors. It omits the
  required status check because these fixtures intentionally fail `quality`;
  the check still runs and fails as the asserted verdict (local ADR-0006).
- `e2e-branches-ruleset` (`29696604`) protects `e2e/*` and nested
  `e2e/<run-id>/<fixture>` branches with a non-fast-forward block. Ephemeral
  branches intentionally allow deletion so the harness can clean up after a run.
- `e2e-tags-ruleset` (`29696603`) protects `*-e2e-*` tags with deletion and
  non-fast-forward blocks so run tags stay write-once.

For container fixtures, a missing or inactive ruleset would cause `attest`,
`verify`, and `publish` to skip, so the harness must still fail if the target ref
is not protected. Non-container fixtures do not have those stages, but still
require protection so PR rules and signed commits are enforced.

### 3.3 Immutable inputs and tooling

- Reusable workflows and actions are pinned: full commit SHAs for third-party
  actions, protected `@v1`/`?ref=v1` for released metadata and canonical fixture
  platform calls, and full `ci-gates` commit SHAs on ephemeral E2E branches.
  Non-container fixtures pin `pipeline-noncontainer.yml`; container fixtures pin
  `pipeline.yml`.
- `mise.toml` includes the `ci-gates` baseline through a pinned `git::` ref.
- Every branch commits the same `bin/mise` wrapper; tool installation comes from
  the baseline plus lockfile, never from `curl | sh` or `wget | sh`.
- Fixture images use digest-pinned bases; no `:latest` or undigested references.
- `pin-lint` must fail, not warn, on floating refs.

### 3.4 Secrets and synthetic secret fixture

- No real secrets, credentials, tokens, or private data are committed to this
  repository.
- Fixture workflows do not receive consumer secrets and do not use secrets in
  `run:` lines.
- `negative-secret` uses a safe synthetic value recognized by `gitleaks`. It
  must not be a working credential and must not be copied into logs or
  artifacts.
- GitHub Push Protection may block pushing a synthetic secret pattern. Handle
  this with an approved test pattern or repository push-protection configuration;
  never disable platform secret scanning or weaken `gitleaks`.

### 3.5 Protected publication and GHCR

- `publish` runs only on protected Git tags and promotes an already built,
  verified digest; fixtures never rebuild during release.
- E2E tags use unique names `<fixture>-e2e-<run-id>` and are never reused or
  moved.
- Fixture image names are unique per fixture to avoid GHCR package collisions.
- Container fixtures use the repository owner's GHCR namespace only; arbitrary
  registries are out of scope.

### 3.6 Self-test credential scope and rotation

The `ci-gates` `self-test` harness uses a narrowly scoped GitHub App
installation token or equivalent fine-grained credential limited to
`richardmoalic/ci-gates-fixtures`:

- `contents: write` — create/delete ephemeral branches and push tags;
- `pull_requests: write` — open and close PR-triggered fixture checks;
- `actions: write` — dispatch `workflow_dispatch` fixtures and observe run
  conclusions and artifacts (`actions: write` includes read);
- `workflows: write` — push ephemeral commits that rewrite
  `.github/workflows/ci.yml` to the candidate `ci-gates` SHA.

GitHub also requires metadata read for fine-grained credentials. The credential
must not be available to fork PRs and must not grant ruleset or repository
administration privileges. Protection changes stay manual and reviewed.

**90-day lifetime policy:** `CI_GATES_FIXTURES_TOKEN` must expire no later than
90 days after issue and is rotated at least every 90 days. Rotate immediately
if exposure is suspected, the repository scope changes, or the token owner or
identity changes. To rotate, create the replacement with the same exact scopes
and a lifetime of at most 90 days, update the `ci-gates` repository secret
`CI_GATES_FIXTURES_TOKEN`, verify a live self-test run succeeds, then revoke
the old token. Never commit, log, or paste the token; store it only as a GitHub
Actions secret.

### 3.7 Gate integrity and assertion integrity

- Never weaken `pin-lint`, `commit-lint`, `secret-scan`, `scan`, `publish`, or
  `consumer-verify` to make a fixture pass.
- No fixture is allowed to bypass a ruleset or reuse a published release tag.
- Self-test asserts exact per-job conclusions and artifacts from
  `fixtures.json`, not only the overall workflow status.
- Upstream failures must not be reported as a successful negative-gate proof.
- A fixture branch missing from the manifest, or a manifest entry missing its
  branch, fails the test.

## 4. Response to failures

- If a gate fails on a fixture: fix the platform or the fixture, then rerun the
  exact fixture and preserve the failure output.
- If protection is missing or skipped: stop E2E, restore the ruleset, and rerun;
  do not treat an unprotected pass as valid.
- If a synthetic secret triggers push protection or a leak alert: verify it is
  the intended test value, rotate or replace it with the approved pattern, and
  do not weaken secret scanning.
- If a fixture behaves unexpectedly, remove or deactivate the fixture rather
  than weakening a security verdict.

## 5. Traceability

| PRD requirement | Control |
|---|---|
| FL-1–FL-6 (metadata `main`, fixture root, manifest) | Metadata-only `main`; `fixtures.json` manifest; `fixtures:check` schema validation |
| RP-1–RP-6 (refs, tags, protection, dispatch) | `main-ruleset`; active fixture-branch, `e2e`-branch, and E2E-tag wildcard rulesets; unique write-once E2E tags; scoped self-test credential |
| TH-1–TH-8 (pinned tooling, commits, secrets) | `bin/mise`, pinned baseline include, `mise.lock`, signed Conventional Commits, metadata CI, synthetic negative-secret pattern |
| EA-1–EA-6 (exact assertions) | `fixtures.json` manifest, `fixtures:check`, `ci-gates` self-test harness |
| ST-1–ST-5 (gate and trust boundary) | Protected rulesets, independent `consumer-verify.yml`, least-privilege fixture workflows, no platform scripts |

## Related documents

- [`architecture.md`](architecture.md)
- [`testing.md`](testing.md)
- [`technical-traps.md`](technical-traps.md)
- [`ci-gates` security requirements](https://github.com/richardmoalic/ci-gates/blob/main/docs/security.md)
- Local ADR-0006: quality-negative fixture branch protection
- `ci-gates` ADR-0006, ADR-0007, ADR-0014, ADR-0015
