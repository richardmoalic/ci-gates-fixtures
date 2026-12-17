# ci-gates-fixtures — negative-secret

Negative non-container fixture for the `ci-gates` self-test. It contains a safe synthetic high-entropy API key that passes `quality` and must fail `secret-scan` in both full-history and pull-request commit-range scans. The value is not a real credential.

This branch pins `ci-gates` to a full commit SHA while the platform has no
`v1` tag (ADR-0005). After the platform release it is promoted to
`@v1`/`?ref=v1`.
