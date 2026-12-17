# docs/bootstrap-fixtures — task list

## Scope

Document the pre-v1 bootstrap fixture path (Option A) and record live
validation results for `app` and `single-image`:

- ADR-0005 permits canonical-named fixture branches to exist pre-v1 pinned to a
  full 40-character `ci-gates` commit SHA, marked `bootstrap` in `fixtures.json`.
- `fixtures.json` schema v2 adds `bootstrap`; metadata CI validates it.
- Docs cover the platform permission-profile split (`pipeline-noncontainer.yml`
  for `app`, `pipeline.yml` for `single-image`), the fixture ruleset's
  `ci / quality / quality` required check, and cleanup of temporary bootstrap
  scaffolding.

## Tasks

- [x] Add local ADR-0005; amend ADR-0002 and ADR-0003; update ADR index.
- [x] Move `fixtures.json` to schema version 2 and mark `app` and
      `single-image` as `bootstrap`.
- [x] Update metadata `mise.toml` validation and pin the baseline include.
- [x] Update PRD, architecture, security, testing, delivery, technical traps,
      README, and AGENTS for bootstrap fixtures and permission-profile entries.
- [x] Live validation: `single-image` PR #6 and protected-branch run
      `49828095745` passed quality, secret-scan, build, image, scan, attest, and
      verify (publish skipped on branch push).
- [x] Live validation: `app` PR #7 run `49831576790` and protected-branch run
      `50043468279` passed quality, secret-scan, build, and scan with only
      `actions: read`, `contents: read`, and `security-events: write`.
- [x] Cleanup PRs #8 (`app`) and #9 (`single-image`) removed temporary
      `fixtures.json`, `_typos.toml`, and metadata tasks; both merged.
- [x] Final cleaned protected-branch runs: `app` `50044079777` passed quality,
      secret-scan, build, and scan with minimal permissions; `single-image`
      `50044164096` passed quality through verify (publish and independent
      verification skipped on branch push).
- [ ] Run checks, commit signed, push branch, open PR, wait metadata `quality`,
      merge.

## Checks

- `./bin/mise lock --check`
- `./bin/mise run fixtures:check`
- `./bin/mise run lint:typos`
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`
- `ci-gates` `pin-lint.sh`
- `git diff --check`

## History snapshot

- Base: `main` at `68ebd781fa0bbc61c50c799f0c33cae7b17aab44`.
- Branch: `docs/bootstrap-fixtures`.
- Platform commits: `41a1e90` (commit-lint PR head fix), `ffb9716` (ADR-0015
  permission-profile entries), `c23a0b1` (Syft source exclusion fix).
- Fixture branches pinned to `c23a0b1` after cleanup PRs #8/#9.
