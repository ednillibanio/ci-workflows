# Stage 03: `codex-review` port

Iteration: [002](README.md). Pull request: to be opened. Branch: `feat/7-codex-review`.

## Scope

Bring the `codex-review` helper (script, installer, tests, brief template and README) into
`scripts/codex-review/`, adapted to this repository and in English, with its source recorded in
`PROVENANCE.md` and its tests in CI (#7). The new tag and the reinstall on the maintainer's
machine wait for the maintainer's confirmation at the end of the iteration.

## Changes

- `scripts/codex-review/`: the five files from the source revision in `PROVENANCE.md`, where
  the helper matched the maintainer's installed copy byte for byte. Adaptations:
  - default base `lab` changed to `main` (script, usage, README, tests);
  - organization-specific credential names and example paths replaced with generic ones; the
    credential-filter test now checks `TF_VAR_*` and `AWS_*` alongside `GH_TOKEN`;
  - tests made portable to macOS: BSD `stat` fallbacks, `wc -l` padding, and the physical temp path
    behind `/var` → `/private/var`;
  - README rewritten for this repository: supported platforms, the review order in `AGENTS.md`,
    the CI jobs that run and lint it;
  - fixes from the stage reviews (see Review): the worktree check covers content, the default
    scope includes uncommitted changes, an empty brief on stdin is rejected, review rounds are
    counted per exact topic, `install.sh` accepts `--install-dir <dir>`, and an empty
    environment works under Bash 3.2.
- `.github/workflows/ci.yml`: the `tests` job also runs `test_codex_review.sh`. No job or check was
  renamed.
- `AGENTS.md`: file map row, command row, and the checks step of the review runs the
  `codex-review` tests when `scripts/codex-review/` changes.
- `README.md`: one paragraph on `codex-review` and its installer.
- `PROVENANCE.md`: source revision and adaptations.
- Issue #7: body translated to English.

## Validation

| Command | Result |
| --- | --- |
| `bash scripts/codex-review/test_codex_review.sh` (Bash 5.3, macOS) | 71 passed, 0 failed |
| Same, with Bash 3.2 first in `PATH` | 71 passed, 0 failed |
| Ported helper against the real Codex (`codex-cli` 0.174.0), this branch, rounds 001 and 002 | ran end to end: records saved, worktree unchanged, exit 2 with findings (see Review) |
| `./tests/test_hooks.sh` | 19 cases passed |
| `pre-commit run --all-files` | passed, ShellCheck included |
| CI on the pull request | |

## Review

- Diff read against `origin/iteration/002-review-and-links`: only #7; no secrets or internal data;
  no source organization name outside `PROVENANCE.md`.
- Codex review (`codex review --base origin/iteration/002-review-and-links`): two findings in the
  helper's guarantees, both inherited from the source and both fixed here.
  - P1: the default scope covered only commits, so uncommitted changes could be approved unseen.
    The preamble now includes `git status`, `git diff HEAD` and untracked files.
  - P2: comparing `git status --porcelain` missed a new edit to an already-modified or untracked
    file. The snapshot now hashes the staged and unstaged diffs and the untracked files. New tests
    cover both cases and staging; with the old snapshot they fail (checked).
- `/code-review` (medium): six findings. The first repeated Codex P2 (fixed above); the other five
  were fixed with tests:
  - review rounds of topic `x` counted records of topic `y-x`: the glob is anchored on the full
    stamp;
  - an empty brief on stdin ran a review with no context: now exit 1;
  - `install.sh --install-dir <dir>` was rejected: both forms are accepted;
  - an empty environment array failed under `set -u` in Bash 3.2: guarded expansion;
  - exit 4 for a missing answer was untested: new fake-codex mode and test.
- Ignored files are outside the worktree check, by design: the records directory is ignored and is
  written during the run.
- `technical-documentation` audit, last, on the module README: the exit table lacked the new
  causes, and installation had no validation step (both fixed). The audit also flagged the
  "last run against `codex-cli` 0.174.0" claim as unproven, which led to the real runs below.
- The ported helper reviewing this branch with the real Codex:
  - round 001, CHANGES REQUESTED: index flags and untracked symlinks escaped the snapshot, and a
    dangling symlink broke it (fixed, with tests); dirty submodule contents are not compared
    (documented); `install.sh` skipped its warnings when nothing changed (fixed);
  - round 002, CHANGES REQUESTED: the exec bit of untracked files was not compared (fixed, with a
    test). Edits to files flagged `assume-unchanged` or `skip-worktree`, and symlink targets that
    differ only in trailing newlines, are documented as limits. The read-only sandbox is the main
    guard and the snapshot is a backstop, so no round 003 was run for these.

## Follow-ups

- Stage 05: decide whether step 3 of the Review section in `AGENTS.md` names `codex-review`.
- After the merge into `main` and the tag, with the maintainer's confirmation: reinstall the
  maintainer's local copy with `scripts/codex-review/install.sh`, and let
  ednillibanio/sapl-next#259 point to this repository.
