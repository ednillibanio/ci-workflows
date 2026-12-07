# AGENTS.md

Rules for agents (Claude Code, Codex and others) working in `ednillibanio/ci-workflows`. This file
holds what you need to work here; [`README.md`](README.md) and the
[operator guide](docs/operator-guide.md) describe the published contracts.

## The repository

Reusable pre-commit hooks and reusable GitHub Actions workflows for personal application
repositories. Consumers pin released tags for hooks and full commit SHAs for workflows, so every
change here is a change to a published contract.

**Nothing internal.** The repository is public, and consumers fetch it without credentials. Never
add secrets, environment configuration, host names, addresses, internal paths or organization data.
A check that needs such data belongs in the consumer repository as a `repo: local` hook.

**English only.** Documentation, comments, messages, commit messages and pull requests are written
in English. Source material ported from other repositories is translated and recorded in
[`PROVENANCE.md`](PROVENANCE.md).

| Path | Purpose |
| --- | --- |
| `.pre-commit-hooks.yaml` | Published hooks: `sem-env`, `check-exec-bit`, `check-shdoc`. |
| `scripts/check_exec_bit.sh` | Source of `check-exec-bit`. Keep its tab indentation. |
| `scripts/check_shdoc.sh` | Source of `check-shdoc`. |
| `tests/test_hooks.sh` | Hook tests in disposable Git repositories. |
| `scripts/codex-review/` | The `codex-review` helper: read-only Codex review with a verdict, its installer, offline tests and brief template. |
| `.github/workflows/*.yml` | Reusable workflows (`workflow_call`) and this repository's own CI. |
| `.github/workflows/test-callers.yml`, `test-pr-title.yml` | Test callers that run each reusable workflow on pull requests to `main`. |
| `.github/test-fixtures/`, `tests/fixtures/` | Inputs for the test callers. |
| `docs/operator-guide.md` | Consumer installation, workflow inputs, release and troubleshooting. |
| `iterations/` | Iteration plans, stage records and the backlog. |
| `PROVENANCE.md` | Origin of adapted code and documentation. |

## Commands

```bash
pre-commit install   # once per clone; install pre-commit first (brew install pre-commit or pipx install pre-commit)
```

| Task | Command |
| --- | --- |
| Hook tests | `./tests/test_hooks.sh` |
| `codex-review` tests | `bash scripts/codex-review/test_codex_review.sh` |
| Repository checks | `pre-commit run --all-files` |

Run the hook tests and the repository checks before every commit that changes `scripts/`, `tests/`, `.pre-commit-hooks.yaml` or a
workflow, and the `codex-review` tests as well when `scripts/codex-review/` changes. CI runs all
three.

## CI checks

Names as shown by `gh pr checks`.

| Check | Workflow | Runs on |
| --- | --- | --- |
| `hygiene` | `ci.yml` | every pull request and push to `main` |
| `secret-scan` | `ci.yml` | every pull request and push to `main` |
| `pr-title` | `ci.yml` | every pull request |
| `tests` | `ci.yml` | every pull request and push to `main` |
| `<caller> / <job>` (for example `secrets / gitleaks`) | `test-callers.yml` | pull requests to `main` and `iteration/**` |
| `sast-execution-error` | `test-callers.yml` | pull requests to `main` and `iteration/**` |
| `title / title` | `test-pr-title.yml` | pull requests to `main` and `iteration/**` |

The required checks for `main` are set in the repository ruleset; `hygiene` and
`sast-execution-error` are among them. Renaming a job renames its check: keep the names, or ask the
maintainer to update the ruleset in the same change.

## Versions

Hook consumers pin a tag (`rev: vX.Y.Z`); workflow consumers pin a full commit SHA. Never pin a
branch. Tags follow SemVer:

- **patch**: a fix that does not change what a hook or workflow accepts or rejects;
- **minor**: a new hook, workflow or input, or a check that starts rejecting something new;
- **major**: a removed or renamed hook, workflow or input, or any change that breaks a consumer
  configuration.

A published tag is never moved or deleted. Create a tag only on explicit request, after the merge
and with green CI on `main`. After each tag, open a pull request that updates the
[current pins](docs/operator-guide.md#current-pins) in the operator guide, the only place that
names the recommended pins (the migration notes name historical commits only). Record any caller change (for example a new permission) in the
[migration notes](docs/operator-guide.md#migration-notes) in the change that introduces it.

## Workflow

Integration branch: `main`. Larger work runs as an iteration (see [`iterations/`](iterations/README.md)):
stage branches merge into `iteration/<NNN>-<slug>`, which merges into `main` once.

1. **Issue** for every piece of work:
   `gh issue create --title "<expected outcome>" --body "<context, what to do, done when>"`.
2. **Branch** from `main`, or from the iteration branch for a stage:
   `git fetch origin && git switch -c <type>/<issue>-<topic> origin/main`.
   Types: `feat`, `fix`, `refactor`, `test`, `docs`, `ci`, `build`, `chore`.
3. **Commits** in Conventional Commits: `<type>(<scope>): <imperative description>`, a body that
   explains why, and `Refs #<N>` at the end.
4. **Pull request** with a title in the same format and a body with what changed, why,
   `Closes #<N>` or `Refs #<N>`, how it was tested and the review result:
   `git push -u origin HEAD && gh pr create --base <main or iteration branch> --title "<type>: <description>" --body "<body>"`.
   Then `gh pr checks --watch`. Fix red CI on the same branch.
5. **Merge** only with the required checks green, the review done and the approval described
   below. Run `gh pr checks <N>` first: if a required check failed or is still running, do not
   merge. Then `gh pr merge <N> --squash --delete-branch`, and confirm the issue closed.

## Review

Before opening a pull request, run these steps in this order. Code reviews come before the
documentation audit because their fixes can change the text the audit checks.

1. **Checks.** Run `./tests/test_hooks.sh` and `pre-commit run --all-files`, plus
   `bash scripts/codex-review/test_codex_review.sh` when `scripts/codex-review/` changes.
2. **Diff read.** Read the whole diff (`git diff origin/<base>...HEAD`). Confirm it covers only the
   issue, has no secret or internal data, and that `README.md`, the operator guide and this file
   follow the change. For workflow changes, confirm permissions are minimal, actions are pinned by
   full SHA with a version comment, and no secret reaches untrusted pull request code.
3. **Code reviews.** Run a code review (`/code-review` in Claude Code) and a Codex review
   (`codex review --base origin/<base>`), each when the tool is available. Iteration 002 ports the
   `codex-review` tool here (#7); if it replaces this command, this step names it.
4. **Fixes.** Fix the findings, or record why one is deferred, then run step 1 again.
5. **Documentation audit, last.** When the diff changes documentation and the
   `technical-documentation` skill is available, run its full audit on the final text of those
   files. Fix what is in scope, then run step 1 again.
6. **Record.** The pull request body lists each review, its findings and what was fixed or deferred.
   A review that did not run is stated as not run, with the reason.

A commit pushed after the pull request opens, such as a CI fix or a requested change, goes through
the same steps for its own diff: checks, diff read and code reviews, then the documentation audit if
it changes documentation, and a line in the pull request body. Fix commits from steps 4 and 5 only
re-run step 1. Before merging, confirm that every commit on the branch is covered.

## Approvals

The maintainer authorizes merges into `main`, tags and repository settings. An iteration issue may
record a broader agreement: when it does, that agreement covers the stage branches, stage pull
requests, their merges into the iteration branch, in-scope fixes and issue comments, and the agent
stops only for what the issue reserves (at least the final merge into `main` and any tag).

## Limits

Never, without explicit request:

- push directly to `main` or force-push a shared branch;
- `git commit --no-verify`, or disable a check to make a commit pass: fix the finding;
- create, move or delete a tag;
- change repository settings on GitHub;
- commit secrets, environment configuration or internal data;
- change another repository (see below).

## Other repositories

Any public repository, such as an upstream action, may be read. Other repositories of the
maintainer, consumers included, may also be analyzed: files, issues, pull requests, CI runs and
logs. Work they need is delegated by opening an issue there, with the context, what to do and when
it is done, linked back to the issue here; record the new issue's link in the issue or pull request
here as well. Comments on existing issues and pull requests in the maintainer's repositories are
allowed too, linked back the same way, and an agent may edit a comment it wrote itself. None of
these needs separate approval.

Without an explicit request from the maintainer, never change another repository: no branches,
commits, pushes, new pull requests, merges, tags, releases, settings, or edits and closures of
existing issues and pull requests, apart from the agent's own comments. That repository's own
session does the work. If its own rules are stricter, follow them.

Consumer impact, such as a new SHA to pin or a new permission on a caller job, is documented in the
[migration notes](docs/operator-guide.md#migration-notes) here and delegated to each affected
consumer with an issue in its repository.
