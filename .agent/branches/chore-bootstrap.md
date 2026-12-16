# chore/bootstrap — task list

## Scope

Bootstrap the `ci-gates-fixtures` repository on `main` before creating fixture
branches. This branch contains ADRs, repository conventions, fixture manifest,
and reproducible tooling configuration. It must not add a runnable consumer
(`ci:build`/`ci:test`) or make `main` a fixture.

## Tasks

- [x] Add repository ADRs for layout, refs, manifest, and tooling baseline.
- [x] Add README, AGENTS, and pull request template.
- [x] Add `fixtures.json` manifest.
- [x] Add `bin/mise`, `mise.toml`, and `mise.lock`.
- [x] Add repository hygiene files and validate configuration.
- [ ] Push branch and open PR.

## Checks

- `./bin/mise install --locked`: passed (21 tools).
- `./bin/mise lock --check`: passed (21 tool versions, 84 platform entries).
- `./bin/mise run fixtures:check`: passed.
- `./bin/mise run lint:typos`: passed.
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`: passed.
- `cog verify --file` on the ADR commit message: passed.
- `scripts/pin-lint.sh` run from `ci-gates`: `pin-lint: OK`.
- `git diff --check`: passed.

## History snapshot

- Base: `main` at `02399db` (`Initial commit`).
- Branch: `chore/bootstrap`.
- Commits: `docs: add fixture repository architecture decisions` and
  `chore: bootstrap fixture repository configuration`.
