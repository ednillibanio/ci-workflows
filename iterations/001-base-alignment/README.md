# Iteration 001: base alignment

Tracking issue: #10. Integration branch: `iteration/001-base-alignment`, created from `main` at
`5f600f1`.

## Goal

Align this repository with its base, [`assembleiarr/ci-workflows`](https://github.com/assembleiarr/ci-workflows),
and with the personal repository standards: an agent workflow, repository hygiene and a CI that
checks this repository itself. Material from the base is translated to English and adapted to
personal projects; [`PROVENANCE.md`](../../PROVENANCE.md) records the source revision.

## Stages

| Stage | Scope | Pull request | Status |
| --- | --- | --- | --- |
| [01 Agent instructions](01-agent-instructions.md) | `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, `iterations/` | #11 | done |
| [02 Repository hygiene and CI](02-hygiene-and-ci.md) | Lint configuration, full pre-commit, split CI, Node 24 action pins, SAST execution-error test through the reusable workflow, `secrets.yml` migration notes | #12 | done |
| [03 `check-exec-bit` portable fix](03-check-exec-bit-remedy.md) | Portable `chmod` plus `git update-index` remedy in messages and docs; tests | #13 | done |
| 04 Housekeeping and closure | Close #1 and #6, backlog for #5 and #7, closure | | planned |

## Approval model

As recorded on #10: the maintainer's agreement covers every stage within the scope above (branches,
commits, pushes, stage pull requests into the integration branch, their merges, reviews, in-scope
fixes and issue comments). The maintainer confirms the final merge into `main`, the patch tag for
the `check-exec-bit` fix, and any repository setting.

## Closure

Filled in by stage 04.
