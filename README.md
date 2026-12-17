# ci-gates-fixtures — negative-cve

Negative container fixture for the `ci-gates` self-test. It contains synthetic `lodash@4.17.20` package metadata with unexempted HIGH findings; upstream stages pass and `scan` must fail while retaining `scan-results` and SARIF.

This branch pins `ci-gates` to a full commit SHA while the platform has no
`v1` tag (ADR-0005). After the platform release it is promoted to
`@v1`/`?ref=v1`.
