# ci-gates-fixtures — negative-contract

Negative non-container fixture for the `ci-gates` self-test. It intentionally omits the required `ci:test` task so the `contract-check` gate fails `quality` before later stages.

This branch pins `ci-gates` to a full commit SHA while the platform has no
`v1` tag (ADR-0005). After the platform release it is promoted to
`@v1`/`?ref=v1`.
