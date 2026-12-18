# ci-gates-fixtures — negative-pin

Negative non-container fixture for the `ci-gates` self-test. The skipped probe job pins an action to a floating tag so `pin-lint` must fail `quality` without relying on a YAML or shell error.

This branch pins `ci-gates` to a full commit SHA while the platform has no
`v1` tag (ADR-0005). After the platform release it is promoted to
`@v1`/`?ref=v1`.
