# docs/record-wildcard-rulesets — task list

## Scope

Add active wildcard GitHub rulesets for fixture branches, ephemeral `e2e/*`
branches, and E2E tags; verify coverage and record the ruleset configuration in
the project documentation and status checklists.

## Tasks

- [x] Create active `fixture-branches-ruleset` for canonical fixture branches.
- [x] Create active `e2e-branches-ruleset` for `e2e/*` and nested
      `e2e/<run-id>/<fixture>` refs.
- [x] Create active `e2e-tags-ruleset` for `*-e2e-*` tags.
- [x] Verify ruleset matching for `app`, `single-image`,
      `negative-consumer-verify`, and `e2e/<run-id>/single-image`.
- [x] Update architecture, security, delivery, PRD, and task docs with active
      ruleset status.
- [ ] Push branch and open PR.

## Checks

- `gh ruleset list`: main + three wildcard rulesets active.
- `gh ruleset check app`: 5 fixture-branch rules apply.
- `gh ruleset check single-image`: 5 fixture-branch rules apply.
- `gh ruleset check negative-consumer-verify`: 5 fixture-branch rules apply.
- `gh ruleset check e2e/20261216-abc/single-image`: 1 e2e-branch rule applies.
- `./bin/mise lock --check`: passed.
- `./bin/mise run fixtures:check`: passed.
- `./bin/mise run lint:typos`: passed.
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`: passed.
- `ci-gates/scripts/pin-lint.sh` (via `./bin/mise exec`): passed.
- `git diff --check`: passed.

## History snapshot

- Base: `main` at `cb2c177` (`chore: add opencode subagents and review commands (#4)`).
- Branch: `docs/record-wildcard-rulesets`.
