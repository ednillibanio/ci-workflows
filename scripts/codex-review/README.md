# codex-review

## Purpose

`codex-review` asks Codex for an independent, read-only review of a git
worktree and returns a machine-checkable verdict. It is the single source of
the helper for the maintainer's personal repositories: install it from a
checkout of this repository with `install.sh`, and do not copy the script into
other repositories.

What it enforces:

- `codex exec --sandbox read-only` in the worktree; HEAD, `git status`,
  the index and its flags, the staged and unstaged diffs and the untracked
  files (symlinks by target) are compared before and after, and any change
  there fails the review. This is a backstop to the read-only sandbox, not
  a complete guard: ignored files, the contents of submodules, edits to files
  flagged `assume-unchanged` or `skip-worktree`, and symlink targets that
  differ only in trailing newlines are not compared;
- an allowlisted environment for Codex (see [Variables](#variables)): no
  GitHub tokens and no cloud or infrastructure credentials reach it;
- a fixed preamble before the brief (read-only rules, branch/HEAD/base,
  scope including uncommitted changes, finding format, verdict line);
- a verdict: the last non-empty line of the answer must be exactly
  `VERDICT: APPROVE` or `VERDICT: CHANGES REQUESTED`;
- records inside the reviewed worktree, in `.agent-runs/codex-reviews/`,
  which must be ignored by that worktree's git.

Where it fits in a review is set by each repository's own rules. In this
repository, the [Review section of `AGENTS.md`](../../AGENTS.md#review) runs the
Codex review after the diff read and before the documentation audit.

## Supported Platforms

Linux and macOS with `bash`, `git` and the `codex` CLI on `PATH`. The tests
pass with Bash 5.3 and with the Bash 3.2 that ships with macOS; the helper was
last run against `codex-cli` 0.174.0. Per-user install; no root needed.

## Contents

- `codex-review.sh`: the helper (entrypoint), installed as `codex-review`
- `install.sh`: idempotent install into `~/.local/bin`
- `brief-template.md`: the brief format
- `test_codex_review.sh`: offline tests with a fake `codex`

## Variables

`install.sh` honours `INSTALL_DIR` (default `~/.local/bin`, same as
`--install-dir`).

`codex-review` passes only these variables to Codex, when set: `HOME`,
`PATH`, `USER`, `LOGNAME`, `SHELL`, `TERM`, `TMPDIR`, `LANG`, `LC_ALL`,
`LC_CTYPE`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME`, `XDG_DATA_HOME`,
`CODEX_HOME`, `CODEX_API_KEY`, `OPENAI_API_KEY`, `OPENAI_BASE_URL`, the
`HTTP(S)_PROXY`/`NO_PROXY` pair (both cases), `SSL_CERT_FILE` and
`SSL_CERT_DIR`. Codex normally authenticates from `~/.codex/auth.json`.

Codex can still read files the user can read (the sandbox is read-only, not
confined to the worktree). Do not keep secrets inside the worktree, and do
not put them in the brief.

## Script Inventory

`codex-review --cd <worktree> [--brief <file>] [--topic <name>] [--base <ref>]`

| Flag | Default | Meaning |
| --- | --- | --- |
| `--cd` | (required) | worktree to review |
| `--brief` | stdin | review brief |
| `--topic` | current branch | name used in the record files |
| `--base` | `main` | base ref; falls back to `origin/<base>` when the local ref is missing |

Records: `<worktree>/.agent-runs/codex-reviews/<YYYYMMDD_HHMMSS>-<topic>-NNN.{brief.md,log,md}`
(the prompt sent, the Codex output, the answer), mode `0600`. `NNN` is the
review round for that topic: 001, 002, ...

| Exit | Meaning |
| --- | --- |
| 0 | `VERDICT: APPROVE` |
| 1 | usage or precondition error (bad flag, missing or empty brief, not a git worktree, unknown base, `.agent-runs/` not ignored, `codex` missing) |
| 2 | `VERDICT: CHANGES REQUESTED` |
| 3 | worktree changed during the review |
| 4 | no answer, or a missing or invalid verdict line |
| 5 | `codex exec` failed |

## Usage

Install (or update) from a checkout of this repository:

```bash
./scripts/codex-review/install.sh
./scripts/codex-review/install.sh --install-dir /tmp/bin --dry-run
```

The first command copies `codex-review.sh` to `~/.local/bin/codex-review` with
mode `0755`. Running it again changes nothing when the installed copy is
identical, and replaces it when it differs. It warns when the install
directory is not on `PATH` or `codex` is missing. To check the result:

```bash
command -v codex-review
codex-review --help
```

Prepare a repository that will be reviewed (once):

```bash
echo '/.agent-runs/' >> .gitignore
```

Review a worktree:

```bash
cp scripts/codex-review/brief-template.md /tmp/brief.md
# fill in /tmp/brief.md
codex-review --cd ~/work/my-app --brief /tmp/brief.md --topic issue-42
echo "exit=$?"
```

The verdict and the record paths go to stdout as `[INFO]` lines; errors go
to stderr as `[ERROR]`.

## Testing

```bash
bash -n scripts/codex-review/codex-review.sh scripts/codex-review/install.sh scripts/codex-review/test_codex_review.sh
shellcheck -x scripts/codex-review/codex-review.sh scripts/codex-review/install.sh scripts/codex-review/test_codex_review.sh
bash scripts/codex-review/test_codex_review.sh
```

The test is offline: a fake `codex` in `PATH` and throwaway git repos. It
covers every exit code, round numbering, brief on stdin, credential
filtering, and `install.sh` idempotency. CI runs it in the
`tests` job of `.github/workflows/ci.yml` on every pull request; the
`hygiene` job lints the scripts with ShellCheck and checks their headers and
executable bits. A real Codex run is not part of the automated tests.

## Related Files

- [`AGENTS.md`](../../AGENTS.md#review): the review order in this repository
- `.gitignore` (`/.agent-runs/`)
- `.github/workflows/ci.yml` (`tests` and `hygiene` jobs)
- [`PROVENANCE.md`](../../PROVENANCE.md): the source revision of this module
