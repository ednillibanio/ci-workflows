# Stage 01: review flow

Iteration: [002](README.md). Pull request: to be opened. Branch: `docs/18-review-flow`.

## Scope

Set the review order in `AGENTS.md` (#18) and finish the cross-repository rule (#16): comments on
pull requests in the maintainer's other repositories, and edits to an agent's own comments. The
links to ednillibanio/app-catalog#26 and #27 wait until those standards merge; both were open when
this stage ran.

## Changes

- `AGENTS.md`, Review: six ordered steps (checks, diff read, code reviews, fixes, documentation
  audit last, record in the pull request body), with the reason for the order and a pre-merge check
  that no commit skipped the reviews. The workflow-change checks moved into the diff read.
- `AGENTS.md`, Other repositories: comments on pull requests are allowed as well as on issues, and
  an agent may edit a comment it wrote itself.
- `CONTRIBUTING.md`: a review step that points to the order in `AGENTS.md`, and the pull request
  description now names the reviews that ran.
- `iterations/002-review-and-links/`: iteration README and this record.

## Validation

| Command | Result |
| --- | --- |
| `./tests/test_hooks.sh` | 19 cases passed |
| `pre-commit run --all-files` | passed |
| CI on the pull request | pending |

## Review

Pending.

## Follow-ups

- Link ednillibanio/app-catalog#26 and #27 from `AGENTS.md` once they merge (recorded on #16 and
  #18).
