# ADR-0006: Quality-negative fixture branch protection

- Status: Accepted
- Date: 2026-12-18
- Amends: ADR-0005

## Context

ADR-0005 placed every canonical fixture branch under
`fixture-branches-ruleset`, including a strict required consumer check
`ci / quality / quality`. Three canonical fixtures intentionally fail that
quality job:

- `negative-contract` omits `ci:test`;
- `negative-pin` contains a floating action for `pin-lint`;
- `negative-lock` has a deliberately out-of-date lockfile.

A required passing quality check makes those branches impossible to create
from `main`, impossible to populate through a bootstrap pull request, and
impossible to promote through the reviewed `@v1` pull request required after
the platform release. Removing the check globally would weaken protection for
every fixture, including the positive fixtures and the non-quality negative
fixtures.

## Decision

Split the fixture-branch protection into two active, zero-bypass rulesets:

1. `fixture-branches-ruleset` (`29696605`) continues to cover `app`,
   `single-image`, `positive-vex`, `negative-secret`, `negative-cve`,
   `negative-vex`, and `negative-consumer-verify`. It keeps deletion and
   non-fast-forward blocks, required signed commits, the pull-request rule
   (squash/rebase only), and the strict required check
   `ci / quality / quality`.
2. `quality-negative-fixture-branches-ruleset` (`29859092`) covers
   `negative-contract`, `negative-pin`, and `negative-lock`. It keeps deletion
   and non-fast-forward blocks, required signed commits, and the pull-request
   rule (squash/rebase only), but omits the required status check. The three
   branches are excluded from `fixture-branches-ruleset` so no passing quality
   check is expected on creation or later pull requests.

Both rulesets have zero bypass actors. The `main` metadata ruleset continues to
require `quality`.

## Rationale

The quality-negative branches exist to prove that the platform gates fail. A
protection rule that requires the same gate to pass prevents the fixture from
existing and would force a fake check, a bypass actor, or an unprotected
branch. The companion ruleset keeps every integrity control that can apply to
an intentionally failing branch while allowing its reviewed bootstrap and
promotion pull requests. The gate itself is not weakened: `quality` still runs
and still fails for the intended reason, and the self-test asserts that exact
failure.

## Consequences

- Quality-negative fixture branches can be created from `main`, populated by a
  bootstrap PR, and promoted after `v1` without disabling protection.
- Quality-negative branches still reject deletion, force pushes, unsigned
  commits, and non-PR merges.
- Quality-passing fixtures continue to require `ci / quality / quality`.
- Ruleset changes remain manual, reviewed repository administration; no
  self-test credential gains ruleset mutation privileges.
- `docs/security.md` and `docs/architecture.md` record both ruleset IDs and
  their coverage.
