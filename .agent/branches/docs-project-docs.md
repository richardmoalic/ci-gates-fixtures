# docs/project-docs — task list

## Scope

Generate the project documentation set for `ci-gates-fixtures` after the PRD:
documentation index, architecture, testing, security, technical traps, and
delivery/acceptance. Link the docs from repository metadata and the PRD.

## Tasks

- [x] Add `docs/README.md`, `architecture.md`, `testing.md`, `security.md`,
      `technical-traps.md`, and `delivery-and-acceptance.md`.
- [x] Link project docs from `README.md`, `AGENTS.md`, and `docs/PRD.md`.
- [x] Validate tooling and documentation checks.
- [ ] Push branch and open PR.

## Checks

- `./bin/mise lock --check`: passed.
- `./bin/mise run fixtures:check`: passed.
- `./bin/mise run lint:typos`: passed.
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`: passed.
- `git diff --check`: passed.
- `ci-gates/scripts/pin-lint.sh` (via `./bin/mise exec`): passed.

## History snapshot

- Base: `main` at `73389fd` (`docs: add fixture repository PRD (#2)`).
- Branch: `docs/project-docs`.
