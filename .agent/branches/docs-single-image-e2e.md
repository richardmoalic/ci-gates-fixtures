# docs/single-image-e2e — task list

## Scope

Record the successful protected-tag E2E for `single-image`, including digest
publish and independent consumer verification, in the fixture repository docs.

## Tasks

- [x] Create signed protected tag `single-image-e2e-20261218-001` at
      `5445aaae143836ad41c18414fb395cb433545a85`.
- [x] Verify run `50190151125`: quality, secret-scan, build, image, scan,
      attest, in-run verify, publish, and independent `verify` all succeeded;
      all five expected artifacts were retained.
- [x] Update architecture, testing, delivery, and branch status docs.
- [ ] Run docs checks, commit signed, push branch, open PR, wait `quality`,
      merge.

## Checks

- `./bin/mise run fixtures:check`
- `./bin/mise run lint:typos`
- `git diff --check`

## History snapshot

- Base: `main` at `a6334382957d685bc84f8a434386b921127e8149`.
- Branch: `docs/single-image-e2e`.
- Live protected-tag run:
  `single-image-e2e-20261218-001` -> `50190151125`.
- Artifacts: `scan-results`, `attest-results`, `verify-results`,
  `publish-results`, `consumer-verify-results`.
