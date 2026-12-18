# ci-gates-fixtures — negative-lock

Negative non-container fixture for the `ci-gates` self-test. It adds an unlocked platform to `lockfile_platforms` so `mise install --locked` succeeds while `mise lock --check` must fail `quality`.

This branch pins `ci-gates` to a full commit SHA while the platform has no
`v1` tag (ADR-0005). After the platform release it is promoted to
`@v1`/`?ref=v1`.
