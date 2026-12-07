# Stage 02: pins in one place

Iteration: [002](README.md). Pull request: to be opened. Branch: `docs/19-pins-in-one-place`.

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
| `./tests/test_hooks.sh` | |
| `pre-commit run --all-files` | |
| `git ls-remote https://github.com/ednillibanio/ci-workflows 'refs/tags/v0.1.1^{}'` | `33e50d2f8f810066af1b2aa0f1637c3bef2362dd` |
| `git grep -e 5f600f1 -e 'v0\.1\.' -e 33e50d2` outside iteration 001 | only the current pins and migration notes |
| CI on the pull request | |

## Review

Pending.

## Follow-ups

- After `v0.2.0` is tagged, update the current pins with its commit (asked with the final merge of
  this iteration).
