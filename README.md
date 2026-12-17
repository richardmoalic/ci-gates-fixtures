# ci-gates-fixtures — negative-consumer-verify

Verification-negative container fixture for the `ci-gates` self-test. The pipeline publishes and smoke-verifies a protected-tag image, while independent `consumer-verify.yml` is called with a mismatched source commit and must fail closed while retaining `consumer-verify-results`.

This branch pins `ci-gates` to a full commit SHA while the platform has no
`v1` tag (ADR-0005). After the platform release it is promoted to
`@v1`/`?ref=v1`.
