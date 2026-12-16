# chore/bootstrap — task list

## Scope

Bootstrap the `ci-gates-fixtures` repository on `main` before creating fixture
branches. This branch contains ADRs, repository conventions, fixture manifest,
and reproducible tooling configuration. It must not add a runnable consumer
(`ci:build`/`ci:test`) or make `main` a fixture.

## Tasks

- [x] Add repository ADRs for layout, refs, manifest, and tooling baseline.
- [ ] Add README, AGENTS, and pull request template.
- [ ] Add `fixtures.json` manifest.
- [ ] Add `bin/mise`, `mise.toml`, and `mise.lock`.
- [ ] Add repository hygiene files and validate configuration.
- [ ] Push branch and open PR.

## Checks

- Pending.

## History snapshot

- Base: `main` at `02399db` (`Initial commit`).
- Branch: `chore/bootstrap`.
