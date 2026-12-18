# AGENTS.md — ci-gates-fixtures

## 1. Overview

`ci-gates-fixtures` hosts the public fixture consumers used by the `ci-gates`
self-test suite. `main` is repository metadata only; each fixture lives on its
own branch as a complete consumer root.

The platform's
[ADR-0014](https://github.com/richardmoalic/ci-gates/blob/main/.agent/decisions/0014-fixture-consumers-and-self-test.md)
is authoritative for the overall fixture architecture. Repository requirements
live in [`docs/PRD.md`](docs/PRD.md), with the full project docs in
[`docs/README.md`](docs/README.md); local decisions live in
[`.agent/decisions/`](.agent/decisions/README.md).

## 2. Rules

1. Never make `main` a consumer root. Do not add `ci:build`/`ci:test` tasks to
   the metadata branch.
2. One fixture per branch. Do not add fixture subdirectories or a
   `consumer_path` contract.
3. Every fixture branch is a complete consumer: `ci.yml`, `mise.toml`,
   `mise.lock`, `bin/mise`, source, and optional `Dockerfile`/`.vex` policy.
4. Use Conventional Commits and signed commits.
5. Pin reusable workflows and baseline includes to `@v1`/`?ref=v1` on canonical
   fixture branches once `v1` exists. Before `v1`, bootstrap fixture branches
   use full 40-character `ci-gates` SHA refs and `bootstrap` manifest status
   (ADR-0005); ephemeral `e2e/*` branches also use full 40-character SHAs. Never
   use `@main` or floating tags.
6. Keep `fixtures.json` and fixture branches in sync. Update the manifest when a
   fixture changes expected jobs, artifacts, or status.
7. Never weaken `pin-lint`, `commit-lint`, `publish` write-once tags, or any
   security gate to make a fixture pass.
8. Keep the repository public and ensure wildcard rulesets cover canonical
   branches, `e2e/*`, and E2E tags so `github.ref_protected` is true.
9. Do not copy platform gate scripts into this repository; consume the pinned
   `ci-gates` workflows and baseline instead.

## 3. Layout

```text
main:
  .agent/decisions/        # local ADRs
  .agent/branches/         # branch task lists
  .github/workflows/ci.yml # metadata validation
  docs/                    # PRD, architecture, testing, security, traps, delivery
  fixtures.json            # fixture manifest
  mise.toml                # pinned ci-gates baseline include
  mise.lock
  bin/mise
```

Fixture branches replace the metadata workflow with a thin consumer workflow
calling `ci-gates/.github/workflows/pipeline.yml` (container fixtures) or
`ci-gates/.github/workflows/pipeline-noncontainer.yml` (non-container fixtures,
which must not request `packages` or `id-token` permissions); they keep the
committed wrapper and baseline include.

## 4. Commands

```bash
./bin/mise install --locked
./bin/mise lock --check
./bin/mise run fixtures:check
./bin/mise run lint:typos
./bin/mise run lint:actionlint -- .github/workflows/*.yml
./bin/mise run commit:lint -- <message-file>
```

## 5. Adding a fixture

1. Update `fixtures.json` on a PR to `main`.
2. Create the fixture branch and replace repository metadata with the consumer
   root files. Before `v1`, create it as a SHA-pinned bootstrap branch with
   `bootstrap` status; after `v1`, pin `@v1`/`?ref=v1` with `active` status.
3. Keep the fixture branch protected by the appropriate zero-bypass
   fixture-branch ruleset; quality-negative branches (`negative-contract`,
   `negative-pin`, `negative-lock`) use the companion ruleset that omits only
   the passing quality check (ADR-0006).
4. Add the fixture to the self-test harness in `ci-gates` and verify exact
   per-job conclusions and artifacts.
