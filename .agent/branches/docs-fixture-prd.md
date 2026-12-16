# docs/fixture-prd — task list

## Scope

Add the fixture repository PRD to document purpose, goals, fixture coverage,
ref and protection rules, assertions, tooling, security constraints, and
acceptance criteria. Link the PRD from repository metadata.

## Tasks

- [x] Add `docs/PRD.md`.
- [x] Link the PRD from `README.md` and `AGENTS.md`.
- [x] Validate tooling and documentation checks.
- [ ] Push branch and open PR.

## Checks

- `./bin/mise lock --check`: passed.
- `./bin/mise run fixtures:check`: passed.
- `./bin/mise run lint:typos`: passed.
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`: passed.
- `git diff --check`: passed.

## History snapshot

- Base: `main` at `4cc96e4` (`chore: bootstrap fixture repository configuration (#1)`).
- Branch: `docs/fixture-prd`.
