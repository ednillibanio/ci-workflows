# Iteration 002: review flow, codex-review port and reusable link check

Tracking issue: #21. Integration branch: `iteration/002-review-and-links`, created from `main` at
`8918e3f`.

## Goal

Give this repository a documented review flow, publish the `codex-review` tool that personal
projects use at every review point, add a reusable link check for consumers, and keep the release
pins in one place.

## Stages

| Stage | Scope | Pull request | Status |
| --- | --- | --- | --- |
| [01 Review flow](01-review-flow.md) | Review order in `AGENTS.md` and `CONTRIBUTING.md`; comments on pull requests in other repositories (#18, #16) | #22 | done |
| [02 Pins in one place](02-pins-in-one-place.md) | `README.md` and the operator guide point to a new "Current pins" section in the operator guide (#19) | #23 | done |
| [03 `codex-review` port](03-codex-review-port.md) | `scripts/codex-review/`, `PROVENANCE.md`, tests in CI (#7) | #24 | in progress |
| 04 Reusable lychee job | Reusable link check workflow, test caller, operator guide (#5) | — | planned |
| 05 Closure | Review flow follow-up, backlog, closure | — | planned |

## Approval model

As recorded on #21: the maintainer's agreement covers every stage within the scope above (branches,
commits, pushes, stage pull requests into the integration branch, their merges, reviews, in-scope
fixes, issue comments and delegation issues in consumer repositories). The maintainer confirms, in
one question at the end, the final merge into `main`, the tag `v0.2.0`, reinstalling the
maintainer's local `codex-review` from this repository, and any repository setting.

## Closure

To be filled in at stage 05.
