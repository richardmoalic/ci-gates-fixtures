# ci-gates-fixtures — single-image

Bootstrap consumer fixture for the `ci-gates` self-test. It builds a minimal
container image, runs the full protected-tag release path, and calls
`consumer-verify.yml` in the same workflow.

This branch pins `ci-gates` to a full commit SHA while the platform has no `v1`
tag (ADR-0005). After the platform release it is promoted to `@v1`/`?ref=v1`.
