# ci-gates-fixtures — negative-vex

Negative container fixture for the `ci-gates` self-test. Its syntactically valid OpenVEX statement targets a different `lodash` version than the installed `4.17.20`, so it passes VEX validation but does not exempt the findings; `scan` must fail after upstream stages pass.

This branch pins `ci-gates` to a full commit SHA while the platform has no
`v1` tag (ADR-0005). After the platform release it is promoted to
`@v1`/`?ref=v1`.
