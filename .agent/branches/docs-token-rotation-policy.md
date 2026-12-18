# docs/token-rotation-policy — task list

## Scope

Document the maximum 90-day lifetime and rotation policy for the
`CI_GATES_FIXTURES_TOKEN` credential used by the `ci-gates` self-test harness,
including its exact least-privilege scopes.

## Tasks

- [x] Add the 90-day expiry and rotation policy to `docs/security.md`,
      `docs/architecture.md`, and ADR-0002.
- [ ] Run metadata checks, commit signed, push branch, open PR, wait for
      metadata `quality`, and merge.

## Checks

- `./bin/mise run fixtures:check`
- `./bin/mise lock --check`
- `./bin/mise run lint:typos`
- `./bin/mise run lint:actionlint -- .github/workflows/*.yml`
- `git diff --check`

## History snapshot

- Base: `main` at `e5397abcc8a1363391b2efed1bf76455ff2c8890` (`#73`).
- Token credential is scoped to `richardmoalic/ci-gates-fixtures` with
  `contents: write`, `pull_requests: write`, `actions: write`, and
  `workflows: write`, plus metadata read.
