# Testing Strategy

Testing for `ci-gates-fixtures`. The requirement is simple: a fixture is only
done when the exact expected job conclusions and artifacts are proven on real
GitHub workflows. Tests must never weaken a gate or downgrade a failure to a
warning.

## 1. Principle

`ci-gates` treats fixture consumers as its end-to-end gate. This repository
supplies the consumers; `ci-gates` supplies the harness and assertions. Metadata
CI tests the repository configuration, while fixture branch runs and the
`ci-gates` `self-test` prove the platform contract end to end.

Negative fixtures are not satisfied by "the workflow failed". They must show
every upstream job passing and only the intended security or policy gate
failing for the intended reason.

## 2. Test layers

| Layer | What | Runs |
|---|---|---|
| Metadata validation | `fixtures.json` shape, lockfile sync, spelling, workflow lint | Every PR and push to `main` |
| Fixture pipeline E2E | A complete consumer branch through `ci-gates` `pipeline.yml` (container) or `pipeline-noncontainer.yml` (minimal-permission non-container) | PR / protected branch / tag dispatch; all ten canonical `active` branches live at `@v1`/`?ref=v1`; `ci-gates` self-test runs on trusted PRs and `v*` tags |
| Negative security/policy | Missing task, floating pin, lock drift, secret leak, unexempted CVE, invalid VEX, bad verification inputs | Live fixture branches; full self-test harness run `50326032849` on PR and `50334194461` on `v1.0.0` |
| Self-test assertions | Exact per-job conclusions and artifacts from `fixtures.json` | `ci-gates` PRs and release tags (implemented; live passes above) |
| Release E2E | Protected tag promotion and independent `consumer-verify.yml` | Validated for `single-image` (all jobs succeed with five artifacts), `positive-vex`, and negative verification for `negative-consumer-verify`; pre-v1 and post-release runs recorded in coverage |
| Portability | Locked installs across `linux-x64` and `linux-arm64` with clean and warm caches | Platform CI/self-test (planned execution matrix) |

## 3. Metadata validation

Run from `main` or any docs/config PR:

```bash
./bin/mise install --locked
./bin/mise lock --check
./bin/mise run fixtures:check
./bin/mise run lint:typos
./bin/mise run lint:actionlint -- .github/workflows/*.yml
```

Metadata CI also runs these checks on every pull request. `fixtures:check`
validates:

- `schema_version == 2`;
- non-empty `fixtures` array;
- unique fixture IDs and branches;
- allowed `status` (`planned`, `bootstrap`, `active`, `deferred`), `kind`, and
  `expected_consumer_verify` values;
- exact `expected_jobs` keys for the eight pipeline jobs; for
  `pipeline-noncontainer.yml` fixtures, container-only jobs absent from the
  entry are still listed and asserted as `skipped` (platform ADR-0015);
- allowed job conclusions: `success`, `failure`, `skipped`;
- artifact list shape.

`pin-lint` from `ci-gates` can be run against this repository during review;
metadata `mise.toml` includes and workflow actions are pinned.

## 4. Fixture matrix

| Fixture | Shape | Expected outcome | Primary assertion |
|---|---|---|---|
| `app` | Non-container app calling `pipeline-noncontainer.yml` with minimal permissions | quality, secret-scan, build, scan pass; image, attest, verify, publish absent/skipped | No `packages` or `id-token` permissions requested; scan gate passes |
| `single-image` | One container image calling `pipeline.yml` + same-run `consumer-verify.yml` | Full pipeline and verification pass | Build → image → SBOM/scan → attest → verify → publish digest → independent verify; protected-tag run `50190151125` passed all jobs with `scan-results`, `attest-results`, `verify-results`, `publish-results`, and `consumer-verify-results`; after promotion to `@v1`, canonical branch run `50341401433` passed through `verify` |
| `positive-vex` | Image with known fixed HIGH/CRITICAL CVE and valid `.vex/vex.json` | Pipeline passes | Matching `not_affected` statement suppresses the finding and is summarized |
| `negative-contract` | Missing `ci:test` | `quality` fails; later jobs skip | Explicit contract error names the task |
| `negative-pin` | Floating action / `:latest` / unpinned include | `quality` fails; later jobs skip | `pin-lint` blocks the input |
| `negative-lock` | `mise.toml` and `mise.lock` out of sync | `quality` fails; later jobs skip | `mise lock --check` blocks the input |
| `negative-secret` | Synthetic secret | `quality` passes; `secret-scan` fails | Full history and PR-range scans both detect it |
| `negative-cve` | Unexempted HIGH/CRITICAL finding | Upstream jobs pass; `scan` fails | `scan-results` and SARIF are retained |
| `negative-vex` | Invalid, expired, or non-matching VEX policy | Upstream jobs pass; `scan` fails | Actionable VEX error, no exemption |
| `negative-consumer-verify` | Mismatched verification inputs | Pipeline passes; `consumer-verify.yml` fails | Verification fails closed |

`multi-image` is deferred until `ci-gates` supports per-target artifact names
and multi-target pipeline outputs. It must remain documented as deferred rather
than silently omitted from planning.

## 5. Assertion rules

The `ci-gates` self-test must assert against `fixtures.json`:

1. Every expected pipeline job has the exact conclusion (`success`, `failure`,
   or `skipped`). Container-only stages absent from `pipeline-noncontainer.yml`
   are treated as `skipped` for non-container fixtures.
2. Every negative fixture has all upstream jobs passing and only the intended
   gate failing.
3. Every applicable positive job passes; intentionally skipped stages are
   recorded as skipped.
4. Required artifacts are present with expected names, including `scan-results`,
   `attest-results`, `verify-results`, `publish-results`, and
   `consumer-verify-results` where applicable.
5. Expected consumer verification outcome is asserted separately from the
   pipeline result.
6. A missing branch, missing manifest entry, unprotected ref, skipped expected
   attestation/promotion, or missing artifact fails the harness.
7. A fixture branch not listed in the manifest fails the harness.

## 6. Fixture execution rules

- Canonical branches and the metadata branch pin `@v1`/`?ref=v1` and use
  `active` status; all ten bootstrap branches were promoted by reviewed PR
  after the `v1.0.0` release (ADR-0005).
- Ephemeral branches are named `e2e/<run-id>/<fixture>`, rewrite platform pins
  to the full 40-character `ci-gates` commit SHA, and contain Conventional
  Commit messages.
- Unique protected tags `<fixture>-e2e-<run-id>` test repeatable publication and
  independent verification. Tags must be OCI-valid; no `/` is allowed.
- Wildcard rulesets must cover canonical branches, `e2e/*`, and E2E tag
  patterns before live E2E runs. `main` protection alone is not enough.
- Quality-negative branches (`negative-contract`, `negative-pin`,
  `negative-lock`) use the zero-bypass companion ruleset that keeps signed
  commits, pull requests, deletion, and non-fast-forward protection while
  omitting the passing `ci / quality / quality` check (ADR-0006). The quality
  job still runs and must fail for the asserted reason.
- A PR-triggered fixture flow covers `BASE_SHA..HEAD_SHA` scanning and commit
  validation; branch dispatch does not cover those paths.
- Fork PRs to `ci-gates` skip remote fixture dispatch because they cannot
  receive the write credential; platform self-CI remains the gate for them.

## 7. Negative-fixture safety

- `negative-secret` uses a safe synthetic pattern that `gitleaks` recognizes and
  that does not contain a real credential.
- If GitHub Push Protection blocks the fixture branch push, configure push
  protection handling for this public test repository or choose a documented
  synthetic pattern; do not disable secret scanning in the platform.
- `negative-cve` and `negative-vex` use minimal, known test inputs and must not
  contain live malware or real vulnerable service credentials.
- `negative-pin` and `negative-lock` must intentionally fail only the target
  gate; they must not rely on an unrelated YAML or shell error.

## 8. Regression policy

- A new fixture or changed expectation requires a `fixtures.json` update in the
  same reviewed change.
- A bug fix in `ci-gates` should add or update a fixture that proves the fixed
  verdict.
- Never skip, weaken, or warn-ify a gate to make a fixture pass. Fix the
  platform or the fixture.
- A self-test failure must identify the exact fixture, job, expected result, and
  actual result rather than only "workflow failed".

## 9. Current coverage

| Layer | Current state |
|---|---|
| Metadata CI, lockfile, manifest, spelling, workflow lint | Implemented on `main` |
| Canonical fixture branches | All ten branches are `active` at `@v1`/`?ref=v1` after reviewed promotion PRs #63–#72; canonical branch runs `50338801017` (`app`), `50341401433` (`single-image`), `50341421201` (`positive-vex`), and the seven negative-fixture runs validated the released baseline |
| Negative fixtures | Live and validated at `@v1`: `negative-contract` (`50341444589`), `negative-pin` (`50341471522`), and `negative-lock` (`50341498759`) fail `quality`; `negative-secret` (`50341637689`) fails `secret-scan`; `negative-cve` (`50341660855`) and `negative-vex` (`50341690331`) pass upstream jobs and fail `scan`; `negative-consumer-verify` passes the pipeline on branch push and fails independent verification on protected E2E tags |
| Self-test harness in `ci-gates` | Implemented and live: PR run `50326032849` at `5fb296e` and post-release run `50334194461` at `v1.0.0` (`01abab3`) asserted all ten fixtures |
| Protected-tag release E2E and consumer verification | `single-image` run `50190151125` passed quality through publish plus independent `verify` with all five artifacts; `positive-vex` run `50187635427` passed quality through publish and retained all four artifacts; `negative-consumer-verify` run `50187635405` passed the pipeline and failed independent `verify` with `consumer-verify-results` retained; post-release self-test fixture runs `50334559706`, `50335195725`, and `50337203046` repeated these paths |
| `linux-x64` and `linux-arm64` clean/warm install matrix | Platforms locked; execution matrix planned |

## Related documents

- [`architecture.md`](architecture.md)
- [`security.md`](security.md)
- [`technical-traps.md`](technical-traps.md)
- [`delivery-and-acceptance.md`](delivery-and-acceptance.md)
- [`ci-gates` testing strategy](https://github.com/richardmoalic/ci-gates/blob/main/docs/testing.md)
- `ci-gates` ADR-0014
- `ci-gates` ADR-0015 (permission-profile entry workflows)
