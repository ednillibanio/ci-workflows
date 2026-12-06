# Stage 03: `check-exec-bit` portable fix

Iteration: [001](README.md). Pull request: #13. Branch: `fix/10-check-exec-bit-remedy`.

## Scope

Make `check-exec-bit` suggest a fix that works on every platform,
`chmod ±x <file> && git update-index --chmod=±x <file>`, in its messages and in the operator guide,
with tests. Same fix as in the base repository (its issue #7).

## Changes

- `scripts/check_exec_bit.sh`: each mode error ends with `Fix: chmod ±x <path> && git update-index
  --chmod=±x <path>`, with the path shell-quoted (`printf %q`) so paths with spaces can be pasted.
  The previous hint, `git update-index --chmod=±x` alone, changes only the index: where
  `core.fileMode` is true (Linux, macOS) the next `git add` stages the working-tree mode again. The
  header documents why both commands are needed. What the hook accepts or rejects is unchanged, so
  this is a patch release.
- `tests/test_hooks.sh`: `expect` takes an optional text that the hook output must contain; three
  failing cases check the printed remedy (plain path, library, path with a space). A new case,
  `exec-remedy-applied`, runs the remedy followed by `git add -A` and expects the hook to pass. The
  remaining Portuguese (comments, case names, messages) is translated to English.
- `docs/operator-guide.md`: the troubleshooting entry shows the command and why both parts matter.

## Validation

| Command | Result |
| --- | --- |
| `./tests/test_hooks.sh` | 19 cases passed (18 before, plus `exec-remedy-applied`) |
| `pre-commit run --all-files` | all hooks passed |
| Manual run on a path with a space | `Fix: chmod +x docker/my\ run.sh && git update-index --chmod=+x docker/my\ run.sh` |
| CI on #13 | all checks green |

## Review

Full diff read against the iteration branch. Checked: tab indentation kept in
`scripts/check_exec_bit.sh`; ShellCheck clean; the text assertions use fixed-string matching, so
the backslash in the quoted path is compared literally; no change to classification or exit codes.

## Follow-ups

The patch tag for this fix is asked together with the final merge into `main`.
