# docs/self-test-pr-base-notes — task list

## Scope

Correct the fixture credential scope documentation and record the PR-base
conflict trap found during the first configured live self-test.

## Tasks

- [x] Correct `CI_GATES_FIXTURES_TOKEN` scopes in `docs/security.md` and
      `docs/architecture.md`.
- [x] Amend local ADR-0002 with `actions: write` and `workflows: write`.
- [x] Document the PR merge-conflict trap.
- [ ] Run fixture docs checks, commit signed, push, open PR, and merge.

## Checks

- `./bin/mise run fixtures:check`
- `./bin/mise run lint:typos`
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`
- `git diff --check`

## History snapshot

- Base: `main` at `ec5742cf65fa21e604aa12b59c255a35a5153dc3`.
- Platform fix: `ci-gates` PR #26 (`fix/self-test-pr-base` at `d0756b5`).
- Live branch self-test `50317883276`: `app` (`50317945511`) and
  `negative-secret` (`50318248499`) passed.
