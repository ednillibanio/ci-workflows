# Stage 02: pins in one place

Iteration: [002](README.md). Pull request: #23. Branch: `docs/19-pins-in-one-place`.

## Scope

Name the current hook tag and workflow SHA in one place and point the rest of the documentation
to it, and remove the operator guide's claim about another repository's plan (#19).

## Changes

- `docs/operator-guide.md`: new "Current pins" section with the hook tag (`v0.1.1`) and the
  workflow SHA (`33e50d2…`, the commit of `v0.1.1`), and the `git ls-remote` command that resolves
  any tag to its commit. "Call reusable workflows" points to it instead of naming `5f600f1`. The
  migration notes name the tag of each commit they mention. The release paragraph says to update
  the current pins after each tag. The closing line no longer refers to another repository's plan:
  each consumer validates a new pin in its own pull request.
- `README.md`: no release number or SHA; links to the current pins and the migration notes.
- `AGENTS.md`, Versions: after each tag, update the current pins; record caller changes in the
  migration notes in the change that introduces them.

## Validation

| Command | Result |
| --- | --- |
| `./tests/test_hooks.sh` | 19 cases passed |
| `pre-commit run --all-files` | passed |
| `git ls-remote https://github.com/ednillibanio/ci-workflows 'refs/tags/v0.1.1^{}'` | `33e50d2f8f810066af1b2aa0f1637c3bef2362dd` |
| `git grep -e 5f600f1 -e 'v0\.1\.' -e 33e50d2` outside iteration 001 | only the current pins and migration notes |
| CI on the pull request | all 16 checks green on #23 |

## Review

- Diff read against `origin/iteration/002-review-and-links`: only #19; no secrets or internal data.
- Codex review (`codex review --base origin/iteration/002-review-and-links`): no findings.
- `/code-review` (medium): six nits, all fixed.
  - "Updated after each tag" could not hold, because a commit cannot name its own SHA. The guide now
    says a pull request updates the table after each tag, and points to the tags page for anything
    newer.
  - "The only place that names them" clashed with the SHAs in the migration notes. The notes now say
    they are history, not pins, and `AGENTS.md` says the same.
  - The hook install section did not reach the pins, which sat under the workflow section.
    "Current pins" is now a top-level section ahead of both, linked from the hook snippet.
  - The first migration note targeted `5f600f1`, which no tag points to. It now targets `33e50d2`
    (`v0.1.1`).
  - Tags are annotated, so a tag's own SHA is not a commit. The guide explains the `^{}` line and
    warns that the tag object's SHA fails as a pin.
  - The iteration README described the stage as pointing to the migration notes. Corrected.
- `technical-documentation` audit, last, with `references/general.md`: the warning about the tag
  object had no matching troubleshooting entry; one was added. Links resolve and the command was
  run.

## Follow-ups

- After `v0.2.0` is tagged, update the current pins with its commit (asked with the final merge of
  this iteration).
