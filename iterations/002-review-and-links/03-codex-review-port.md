# Stage 03: `codex-review` port

Iteration: [002](README.md). Pull request: to be opened. Branch: `feat/7-codex-review`.

## Scope

Bring the `codex-review` helper (script, installer, tests, brief template and README) into
`scripts/codex-review/`, adapted to this repository and in English, with its source recorded in
`PROVENANCE.md` and its tests in CI (#7). The new tag and the reinstall on the maintainer's
machine wait for the maintainer's confirmation at the end of the iteration.

## Changes

- `scripts/codex-review/`: the five files from the source revision in `PROVENANCE.md`, where the helper
  matched the maintainer's installed copy byte for byte. Adaptations:
  - default base `lab` changed to `main` (script, usage, README, tests);
  - organization-specific credential names and example paths replaced with generic ones; the
    credential-filter test now checks `TF_VAR_*` and `AWS_*` alongside `GH_TOKEN`;
  - tests made portable to macOS: BSD `stat` fallbacks, `wc -l` padding, and the physical temp path
    behind `/var` → `/private/var`;
  - README rewritten for this repository: supported platforms, the review order in `AGENTS.md`,
    the CI jobs that run and lint it.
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
| `bash scripts/codex-review/test_codex_review.sh` (Bash 5.3, macOS) | 54 passed, 0 failed |
| Same, with Bash 3.2 first in `PATH` | 54 passed, 0 failed |
| `./tests/test_hooks.sh` | 19 cases passed |
| `pre-commit run --all-files` | passed, ShellCheck included |
| CI on the pull request | |

## Review

Pending.

## Follow-ups

- Stage 05: decide whether step 3 of the Review section in `AGENTS.md` names `codex-review`.
- After the merge into `main` and the tag, with the maintainer's confirmation: reinstall the
  maintainer's local copy with `scripts/codex-review/install.sh`, and let
  ednillibanio/sapl-next#259 point to this repository.
