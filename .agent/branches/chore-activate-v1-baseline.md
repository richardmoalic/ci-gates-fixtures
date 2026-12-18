# chore/activate-v1-baseline — task list

## Scope

Activate the released `ci-gates` `v1` baseline on the fixture metadata branch
after the ten canonical fixture branches were promoted through reviewed PRs
#63–#72.

## Tasks

- [x] Promote all ten canonical fixture branches to `?ref=v1`/`@v1` and verify
      intended positive and negative branch runs.
- [x] Update `fixtures.json` statuses from `bootstrap` to `active`.
- [x] Switch the metadata baseline include to `?ref=v1` and verify `mise.lock`.
- [x] Record live self-test and promotion evidence in README, AGENTS, ADRs, and
      fixture docs.
- [ ] Run fixture metadata checks, commit signed, push, open PR, and merge.

## Checks

- `./bin/mise lock --check`
- `./bin/mise run fixtures:check`
- `./bin/mise run lint:typos`
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`
- `git diff --check`

## History snapshot

- Base: `main` at `5f01cc52c8021e0653f102e7068b3410d228ab46`.
- Platform release: `v1.0.0` and moving `v1` signed tags both resolve to
  `01abab37609d4263ccfd7278e4619d88f4bb7d78`.
- Platform self-test: PR run `50326032849` at `5fb296e` passed all ten
  fixtures; post-release run `50334194461` at `v1.0.0` passed all ten fixtures
  after transient failure `50330926188`.
- Fixture promotion PRs: #63–#72.
