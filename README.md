# ci-gates-fixtures

Public fixture consumers for [`ci-gates`](https://github.com/richardmoalic/ci-gates).
One fixture per branch, each branch a complete consumer root so the
`ci-gates` self-test exercises the same GitHub Actions, OIDC, GHCR, and
protected-ref paths as real consumers.

## Branch model

- `main` — repository metadata only: README, AGENTS, ADRs, `fixtures.json`, and
  tooling configuration. It is not a runnable consumer.
- `app`, `single-image`, `positive-vex`, `negative-*` — long-lived canonical
  fixture branches pinned to `ci-gates@v1`/`?ref=v1`. They were bootstrapped on
  full commit SHAs before `v1` and promoted through reviewed pull requests after
  the `v1.0.0` release (ADR-0005).
- `e2e/<run-id>/<fixture>` — ephemeral SHA-pinned branches created by the
  `ci-gates` `self-test` harness for unmerged platform commits.
- `<fixture>-e2e-<run-id>` — unique protected E2E tags; write-once and never
  reused.

See the [PRD](docs/PRD.md) for requirements and acceptance criteria, and the
[local ADRs](.agent/decisions/README.md) for the layout, ref, manifest, and
tooling decisions.

## Fixtures

| Fixture | Kind | Proves |
|---|---|---|
| `app` | positive | Non-container `pipeline-noncontainer.yml` passes quality, secret-scan, build, and scan with minimal permissions; image, attest, verify, and publish are absent/skip cleanly. |
| `single-image` | positive | Full build → image → scan → attest → verify → publish → independent verification path. |
| `positive-vex` | positive | A valid OpenVEX `not_affected` statement suppresses a known fixed finding. |
| `negative-contract` | negative | Missing `ci:test` fails `quality` in `contract-check` with an explicit message. |
| `negative-pin` | negative | Floating action, image, or `mise.toml` include refs fail `quality` in `pin-lint`. |
| `negative-lock` | negative | Out-of-sync `mise.toml` and `mise.lock` fail `quality` at `mise lock --check`. |
| `negative-secret` | negative | A synthetic leaked secret passes `quality` and fails `secret-scan`. |
| `negative-cve` | negative | An unexempted HIGH/CRITICAL finding fails `scan` after upstream stages pass. |
| `negative-vex` | negative | Invalid, expired, or non-matching VEX policy fails `scan` with an actionable error. |
| `negative-consumer-verify` | verification | Mismatched verification inputs fail `consumer-verify.yml` closed. |

`multi-image` is deferred until `ci-gates` supports per-target artifact names and
multi-target pipeline outputs.

## Documentation

Start with the [documentation index](docs/README.md):

- [PRD](docs/PRD.md) — requirements and acceptance criteria
- [Architecture](docs/architecture.md) — branch model, execution flow, manifest, refs, and protection
- [Testing](docs/testing.md) — fixture matrix, assertions, and execution rules
- [Security](docs/security.md) — trust model, controls, and credential scope
- [Technical traps](docs/technical-traps.md) — known failure modes and fixes
- [Delivery and acceptance](docs/delivery-and-acceptance.md) — milestones and Definition of Done

## Tooling

```bash
./bin/mise install --locked
./bin/mise lock --check
./bin/mise run fixtures:check
./bin/mise run lint:typos
./bin/mise run lint:actionlint -- .github/workflows/*.yml
```

`mise.toml` includes the `ci-gates` baseline manifest at a pinned `git::` ref.
The metadata branch and canonical fixture branches pin `?ref=v1`; ephemeral
`e2e/*` branches pin the full candidate commit SHA. Non-container fixtures call
`pipeline-noncontainer.yml`; container fixtures call `pipeline.yml`.

## Repository protection

The repository must be public so GitHub rulesets make `github.ref_protected`
true. Protect canonical fixture branches, `e2e/*`, and the E2E tag patterns
with wildcard rulesets. Quality-passing fixture branches require signed commits,
a pull request, and the passing `ci / quality / quality` check. The three
intentionally quality-failing branches (`negative-contract`, `negative-pin`,
`negative-lock`) use a zero-bypass companion ruleset that keeps signed commits,
pull requests, deletion, and non-fast-forward protection while omitting the
passing check (ADR-0006). Never weaken `pin-lint`, `commit-lint`, or write-once
tag rules to make a fixture run pass.
