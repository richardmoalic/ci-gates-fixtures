# docs/quality-negative-ruleset — task list

## Scope

Document the split fixture-branch protection and the completed pre-v1 bootstrap
fixture set:

- ADR-0006 records the zero-bypass companion ruleset for quality-negative
  fixtures (`negative-contract`, `negative-pin`, `negative-lock`) that keeps
  signed commits, pull requests, deletion, and non-fast-forward protection while
  omitting the passing `ci / quality / quality` check.
- `fixtures.json` marks all ten canonical fixtures `bootstrap`.
- `docs/security.md` and `docs/architecture.md` record both ruleset IDs and
  coverage; testing, delivery, README, AGENTS, and technical traps are updated.
- Metadata and fixture branches pin platform commit
  `bb3bdef4ba96c8da9f72c3ea0baa3f86a5ff5db8`, including the full-history
  secret-scan scope fix.

## Tasks

- [x] Update `fixture-branches-ruleset` (`29696605`) to exclude the three
      quality-negative branches.
- [x] Create active, zero-bypass
      `quality-negative-fixture-branches-ruleset` (`29859092`) with deletion,
      non-fast-forward, signed-commit, and pull-request rules.
- [x] Verify ruleset resolution with `gh ruleset check`.
- [x] Add ADR-0006; amend ADR-0005 and the ADR index.
- [x] Create all eight new canonical fixture branches and populate them through
      reviewed bootstrap/pin PRs.
- [x] Update all ten canonical branches plus metadata `main` to platform commit
      `bb3bdef4`.
- [x] Live-validate branch runs for all ten fixtures and protected-tag E2E for
      `positive-vex` (`50187635427`) and `negative-consumer-verify`
      (`50187635405`).
- [x] Update `fixtures.json`, security, architecture, testing, delivery, README,
      AGENTS, and technical-traps documentation.
- [ ] Run metadata checks, commit signed, push branch, open PR, wait metadata
      `quality`, merge.

## Checks

- `./bin/mise install --locked`
- `./bin/mise lock --check`
- `./bin/mise run fixtures:check`
- `./bin/mise run lint:typos`
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`
- `git diff --check`

## History snapshot

- Base: `main` at `eca56acfa2b15d339e43197dd6c865e980fc5a80`.
- Branch: `docs/quality-negative-ruleset`.
- Platform commits: `bb3bdef` (full-history secret-scan scoped to `HEAD`,
  platform PR #23), `1b9145e` (consumer-verify failure artifact retained).
- Fixture PRs: bootstrap #11–#13; pin updates #19–#26 and #27–#34; metadata
  `negative-consumer-verify` VEX fix #35; `app`/`single-image` pin updates
  #36–#37; bootstrap-check helper PRs #14–#18 closed without merge.
- Live branch runs: `app` `50188433655`, `single-image` `50188451371`,
  `positive-vex` `50185835092`, `negative-contract` `50185863907`,
  `negative-pin` `50185885725`, `negative-lock` `50185909459`,
  `negative-secret` `50185937947`, `negative-cve` `50185962598`,
  `negative-vex` `50185988857` (rerun attempt 2), `negative-consumer-verify`
  `50187115573`.
- Protected-tag runs: `single-image-e2e-20261218-001` `50190151125` (all jobs
  success including independent `verify`, five artifacts), `positive-vex-e2e-20261218-001`
  `50187635427` (all pipeline jobs success, four artifacts),
  `negative-consumer-verify-e2e-20261218-001` `50187635405` (pipeline success
  through publish; independent `verify` failure, `consumer-verify-results`
  retained).
