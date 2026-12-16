# chore/opencode-review-commands — task list

## Scope

Add the OpenCode read-only subagents and review/PR commands, identical to the
configuration in `ci-gates`.

## Tasks

- [x] Copy `.opencode/agents/` and `.opencode/commands/` from `ci-gates`.
- [x] Verify the files are identical to `ci-gates`.
- [x] Validate tooling and repository checks.
- [ ] Push branch and open PR.

## Checks

- `diff -ru` against `ci-gates/.opencode`: identical.
- `./bin/mise lock --check`: passed.
- `./bin/mise run fixtures:check`: passed.
- `./bin/mise run lint:typos`: passed.
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`: passed.
- `ci-gates/scripts/pin-lint.sh` (via `./bin/mise exec`): passed.
- `git diff --check`: passed.

## History snapshot

- Base: `main` at `59cb856` (`docs: add fixture repository project documentation (#3)`).
- Branch: `chore/opencode-review-commands`.
