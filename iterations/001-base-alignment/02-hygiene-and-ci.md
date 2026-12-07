# Stage 02: repository hygiene and CI

Iteration: [001](README.md). Pull request: #12. Branch: `ci/10-hygiene-and-ci`.

## Scope

Port the base hygiene configuration and CI, move the actions to Node 24, route the SAST
execution-error test through the reusable workflow (#6), add the lychee offline hook (hook part
of #5), and the `secrets.yml` follow-ups from #9 recorded on #10.

## Changes

- `.editorconfig`, `.gitattributes`, `.markdownlint.jsonc`, `.yamllint.yaml`: from the base at
  `edd60ec`, in English. `LICENSE` keeps its verbatim indentation; yamllint ignores the
  intentionally malformed SAST fixture.
- `.pre-commit-config.yaml`: the full base set (gitleaks, pre-commit-hooks, editorconfig-checker,
  conventional-pre-commit, markdownlint, lychee offline, ShellCheck, shell syntax, yamllint,
  actionlint) plus this repository's hooks from the working tree. The `test-hooks` hook moved to
  the `tests` CI job.
- `ci.yml`: `hygiene`, `secret-scan` (gitleaks CLI on the whole history, checksum verified),
  `pr-title` and `tests` jobs, with timeouts, concurrency, and a pre-commit cache that only pushes
  to `main` save. Job `hygiene` keeps its name because the ruleset of `main` requires it.
- Actions: every pin moved to a Node 24 release, by full SHA with a version comment: checkout
  v7.0.1, setup-python v7.1.0, setup-java v6.3.0, setup-node v7.2.0, upload-artifact v7.0.2, cache
  v6.1.0, action-semantic-pull-request v6.1.4, gitleaks-action v3.0.0, trivy-action v0.36.0 (its
  internal cache step is v5). GitHub removed Node 20 from hosted runners on 2026-09-16; consumers
  pinned at `5f600f1` see the "forced to run on Node.js 24" warning.
- `hygiene.yml`: installs pre-commit with pip and caches with `actions/cache` instead of
  `pre-commit/action`, whose latest release still uses the Node 20 `actions/cache@v4`. Same input.
- Every checkout sets `persist-credentials: false`.
- `sast.yml`: test-only `expect-scan-error` input. `test-callers.yml` calls `sast.yml` with the
  invalid configuration (`sast-invalid-config`), and the `sast-execution-error` job, a required
  check, asserts that call succeeded.
- `test-callers.yml`, `test-pr-title.yml`: also run on pull requests into `iteration/**`.
- `docs/operator-guide.md`, `README.md`: pin `5f600f1` or later instead of `d9e8db9`; migration
  note (bump the SHA and grant `pull-requests: read` to the secret-scan caller job in the same
  change); the scope is needed for every event, not only `pull_request`; Node 24 note; new checks.
- `AGENTS.md`: CI-checks table for the split CI. `PROVENANCE.md`: base revision for the ported
  configuration.

## Validation

| Command | Result |
| --- | --- |
| `./tests/test_hooks.sh` | 18 cases passed |
| `pre-commit run --all-files` | all 15 hooks passed (container hooks run locally with a Docker context that mounts the repository) |
| CI on #12 | 16 checks green: `hygiene`, `secret-scan`, `pr-title`, `tests`, `title / title`, and every test caller, including `sast-invalid-config / semgrep` and `sast-execution-error` |
| `sast-invalid-config` log | Semgrep exited with code 7 on the malformed rules; the assertion step printed "Semgrep failed as expected" |
| Check-run annotations | no Node.js deprecation annotation on any job of the pull request runs |

## Review

Full diff read against the iteration branch. Checked: minimal permissions unchanged; every action
pinned by full SHA with a version comment and verified against its release tag; no secret reaches
pull request code; the two required check names (`hygiene`, `sast-execution-error`) still exist;
the release notes of each major action bump list no input change affecting these workflows
(setup-node v6 limits automatic caching to npm, and `frontend.yml` sets no cache).

## Follow-ups

- Recommended for the maintainer, not required: add `secret-scan`, `pr-title` and `tests` to the
  required checks of `main`.
- Reusable lychee job (rest of #5): stage 04 records it in the backlog.
