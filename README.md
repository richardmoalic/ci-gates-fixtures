# ci-gates-fixtures — app

Bootstrap non-container consumer fixture for the `ci-gates` self-test. It
verifies the clean skip path for container-only stages.

This branch pins `ci-gates` to a full commit SHA while the platform has no `v1`
tag (ADR-0005). After the platform release it is promoted to `@v1`/`?ref=v1`.
