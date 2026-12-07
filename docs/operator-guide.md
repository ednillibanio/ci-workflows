# Operator guide

This public repository provides versioned pre-commit hooks and reusable GitHub Actions workflows for personal application repositories. Do not add secrets or organization-specific infrastructure details.

## Current pins

This section is the only place that names the recommended pins.

| Consumer | Pin |
| --- | --- |
| Hooks (`rev:` in `.pre-commit-config.yaml`) | `v0.1.1` |
| Workflows (`uses: ...@<sha>`) | `33e50d2f8f810066af1b2aa0f1637c3bef2362dd`, the commit of `v0.1.1` |

Release tags are annotated, so a tag's own SHA is not a commit. To get the commit a tag points to, run `git ls-remote https://github.com/ednillibanio/ci-workflows 'refs/tags/vX.Y.Z^{}'` and use the SHA on the `^{}` line. Without `^{}`, the command prints the tag object's SHA, and a workflow call pinned to it fails.

A commit cannot name its own SHA, so this table is updated by a pull request after each tag. Until that pull request merges, a newer tag may already exist: check the [tags](https://github.com/ednillibanio/ci-workflows/tags) for the latest one.

## Install hooks in a consumer repository

Add the hooks to its `.pre-commit-config.yaml` and pin the hook tag from [current pins](#current-pins):

```yaml
repos:
  - repo: https://github.com/ednillibanio/ci-workflows
    rev: vX.Y.Z
    hooks:
      - id: sem-env
      - id: check-exec-bit
      - id: check-shdoc
```

Run `pre-commit install` once per clone and `pre-commit run --all-files` to validate all tracked files. `.env.example` and `.env.prod.example` are allowed; real environment files are rejected. Shell hooks require Bash and Git.

## Call reusable workflows

Use full commit SHAs when calling workflows, and pass only the inputs documented in each workflow's `workflow_call` declaration. Pin the commit SHA listed under [current pins](#current-pins), and apply the [migration notes](#migration-notes) between your current pin and the new one. Use `pull_request` callers without secrets. Workflows that inspect caller files check out `github.repository`, which is the caller repository in the called workflow context, without persisting credentials. The PR-title workflow reads pull request metadata and does not check out code. Restrict caller permissions to the minimum required.

The secret-scan caller job needs `contents: read` and `pull-requests: read`:

```yaml
jobs:
  secrets:
    permissions:
      contents: read
      pull-requests: read
    uses: ednillibanio/ci-workflows/.github/workflows/secrets.yml@<full-commit-sha>
```

The scope is needed for every event that runs the caller, not only `pull_request`: `secrets.yml` declares it, and a called workflow cannot hold more permissions than its caller job grants, so a caller that restricts its token permissions (as recommended) without granting this scope fails before the scan starts, on `push` and `workflow_dispatch` as well as `pull_request`. On pull requests, gitleaks-action also uses the scope to list the pull request commits; without it that request fails with HTTP 403 in private repositories.

`.github/workflows/test-callers.yml` exercises each reusable workflow on pull requests to `main` and to `iteration/**` branches, and can also be run with `workflow_dispatch`; the PR-title caller runs on its documented pull-request event types.

### Migration notes

These notes name the commits where a caller change became necessary. They are history, not pins: pin what [current pins](#current-pins) lists.

- **From `d9e8db9` (`v0.1.0`) or earlier to `33e50d2` (`v0.1.1`) or later**: bump the SHA and add `pull-requests: read` to the secret-scan caller job in the same change. With restricted caller permissions, bumping the SHA alone breaks the secret scan on every event; adding the scope alone is harmless but keeps the old workflow.
- **Node 24 actions**: every action in the reusable workflows runs on Node 24 from `33e50d2` (`v0.1.1`), the commit that closes iteration 001. Self-hosted runners need Actions Runner 2.327.1 or later; GitHub-hosted runners need no change. `hygiene.yml` installs pre-commit with pip instead of `pre-commit/action`; its input is unchanged.

The backend workflow starts PostgreSQL 16 and Redis 7 service containers for tests that connect to `localhost:5432` and `localhost:6379`. PostgreSQL uses the test-only database `saplnext_test` with the `sapl` user and password; do not use these values outside disposable CI services. Semgrep runs `semgrep scan --no-error`, so findings are informational while installation, rule configuration, and scanner execution errors still fail the workflow. Findings are uploaded as the `semgrep-report` artifact. The `scan-path` and `config` inputs support focused scans and the test caller. The `expect-scan-error` input is for this repository's tests only: it inverts the scan result and skips the report upload.

Workflows cover hygiene, history-wide secret scanning, pull request titles, Maven tests, pnpm build/lint/test, Semgrep, Trivy dependency scanning and separate backend/frontend CycloneDX SBOM artifacts. Findings in SAST and dependency scans are informational initially; scanner execution errors should fail the job. The SAST caller tests check both a finding report and, through `sast.yml` with an invalid configuration, that scanner errors fail.

## Develop and validate

From the repository root, run:

```sh
./tests/test_hooks.sh
pre-commit run --all-files
```

The hook tests create disposable Git repositories and check passing and failing cases. The pre-commit configuration also runs gitleaks, editorconfig-checker, markdownlint, lychee (offline relative links and anchors), ShellCheck, shell syntax, yamllint and actionlint; ShellCheck and lychee run in containers and need a running Docker engine. CI runs both in its `hygiene` and `tests` jobs, plus a history-wide `secret-scan` and a `pr-title` check. A green local test does not prove a GitHub-hosted reusable workflow works; invoke the test callers and inspect their outputs and artifacts.

## Version and troubleshooting

After review and required checks pass, version hooks with SemVer tags, then open a pull request that updates [current pins](#current-pins). Consumers pin immutable tags for pre-commit hooks and full commit SHAs for Actions workflows. Never move or delete a published tag.

- Hook fetch fails: check GitHub access and the pinned tag or SHA.
- A workflow call cannot resolve its pinned SHA: confirm it is a commit SHA, the `^{}` line printed by the command under [current pins](#current-pins), not the SHA of the annotated tag object.
- `.env` is rejected: keep real values in ignored local files or a secret store; only the documented example names are permitted.
- Executable-bit check fails: entrypoints need Git mode `100755`; sourced libraries should be `100644`. Run the command the error prints, for example `chmod +x run.sh && git update-index --chmod=+x run.sh` (or `-x` for a library), then commit. Both parts are needed: `git update-index --chmod` alone changes only the index, and the next `git add` restores the working-tree mode where `core.fileMode` is true (Linux, macOS); `chmod` alone does nothing where `core.fileMode` is false (Windows).
- shdoc check fails: add `@file`, `@brief`, `@description`, and `@example` to the header of the executable script.
- Scanner findings appear: inspect the report and track findings; distinguish them from scanner startup or infrastructure failures.
- SBOM artifact is missing: inspect the Trivy step and confirm the corresponding backend/frontend path exists in the caller.

GitHub-hosted test callers validate the reusable workflows in this repository. They do not prove that a given consumer works: each consumer validates a new pin in its own pull request.
