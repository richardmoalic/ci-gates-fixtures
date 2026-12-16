# ADR-0001: One consumer root per branch in a dedicated fixtures repository

- Status: Accepted
- Date: 2026-12-16

## Context

`ci-gates` validates consumer configuration and tasks at the repository checkout
root. Fixtures must preserve that exact shape so they exercise the same
`quality`, `secret-scan`, `build`, `scan`, `attest`, `verify`, and `publish`
paths as real consumers. Platform ADR-0014 chose a separate public fixtures
repository, but this repository still needs a layout for hosting several
fixtures.

Storing fixtures as subdirectories in one checkout would require a
`consumer_path` input across the public pipeline contract and would stop each
fixture from owning an independent root-level `mise.toml`, lockfile, workflow,
and Dockerfile.

## Decision

Use `main` only for repository metadata and fixture coordination: README,
AGENTS, ADRs, `fixtures.json`, and repository tooling. Do not make `main` a
runnable consumer.

Each fixture lives on its own long-lived branch as a complete consumer root.
The branch name is the fixture ID (`app`, `single-image`, `positive-vex`,
`negative-*`). Every fixture branch owns its `ci.yml`, `mise.toml`, `mise.lock`,
`bin/mise`, source files, and optional `Dockerfile` or `.vex` policy.

Do not create fixture subdirectories or add a `consumer_path` contract. Defer
the planned `multi-image` fixture until `ci-gates` supports per-target artifact
names and multi-target pipeline outputs.

## Rationale

Root-based branches exercise the exact public consumer contract and the real
cross-repository workflow boundary. Each fixture gets an isolated lockfile,
image name, tag namespace, and failure mode. Keeping `main` non-runnable
prevents an accidental publication or a hidden "main" fixture.

## Consequences

- Fixtures are long-lived branches; shared convention changes must be applied to
  each branch deliberately.
- `main` can change without triggering a consumer pipeline, while fixture
  branches must keep passing their own pipeline.
- Adding a fixture requires a new branch, a `fixtures.json` entry, and any
  required ruleset update.
