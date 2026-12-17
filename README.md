# ci-gates-fixtures — positive-vex

Positive container fixture for the `ci-gates` self-test. It contains synthetic `lodash@4.17.20` package metadata with known fixed HIGH findings and a valid OpenVEX `not_affected` policy that suppresses them. The VEX maximum age is extended to 3650 days so the committed static document remains valid for the fixture lifetime.

This branch pins `ci-gates` to a full commit SHA while the platform has no
`v1` tag (ADR-0005). After the platform release it is promoted to
`@v1`/`?ref=v1`.
