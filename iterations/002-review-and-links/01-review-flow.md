# Stage 01: review flow

Iteration: [002](README.md). Pull request: #22. Branch: `docs/18-review-flow`.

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
| CI on the pull request | all 16 checks green on #22 |

## Review

Run in the order this stage sets.

- Diff read against `origin/iteration/002-review-and-links`: only #18, #16 and the iteration files;
  no secrets or internal data.
- Codex review (`codex review --base origin/iteration/002-review-and-links`): no findings.
- `/code-review` (medium): seven findings, all fixed.
  - The pre-merge check contradicted steps 4 and 5 and skipped the audit and the record for late
    commits. Rewritten: a commit pushed after the pull request opens goes through the same steps
    for its own diff; fix commits from steps 4 and 5 only re-run step 1.
  - The never-list for other repositories still forbade editing existing issues without the
    own-comment exception, and did not cover existing pull requests. Both added.
  - The iteration README named a local install path. Replaced with a neutral description.
  - Step 3 did not say how it relates to the `codex-review` port. A sentence now says stage 03 may
    rename the command.
  - This record had no review results; filled in here.
- `technical-documentation` audit, last, with `references/general.md`: one line over the 100-column
  wrap (fixed); the `#7` reference in step 3 is temporary (follow-up below); commands checked
  against `codex review --help` and the `AGENTS.md#review` anchor resolves.

## Follow-ups

- Stage 05: replace the `#7` sentence in step 3 of the Review section with the final command.
- Link ednillibanio/app-catalog#26 and #27 from `AGENTS.md` once they merge (recorded on #16 and
  #18).
