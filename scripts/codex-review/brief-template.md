<!--
Brief template for codex-review. Copy it, fill it in, and pass it with
--brief (or on stdin). codex-review prepends a fixed preamble (read-only
rules, branch/HEAD/base, finding format, verdict line), so the brief only
carries what Codex cannot infer from the worktree.

Never put secrets in a brief: no passwords, tokens, cloud credentials or
configuration with real secret values. The brief is saved under
.agent-runs/codex-reviews/ and sent to Codex.

The Codex sandbox has no network: paste the issue/PR text it needs instead
of linking to it. Write the brief in the language you want the answer in.
-->

## What to review

<!-- One of: -->
- Commits <sha>..<sha> on branch <branch>: `git log <base>..HEAD`, `git show <sha>`.
- The whole change: `git diff <base>...HEAD`.
- A plan or document: `<path>` (no code change yet).

Files in scope: <paths>. Out of scope: <paths or topics>.

## Context

<!-- Why the change exists, what it must do, constraints, decisions already
taken. Paste the relevant issue text here (Codex cannot reach GitHub). -->

## Already tested (and how)

<!-- Commands run and their result, platforms, idempotency checks. Say what
was NOT tested. Codex's sandbox is read-only, so it should not re-run tests
that write to disk. -->

- `bash -n` / `shellcheck -x`: <result>
- <test command>: <result>
- Not tested: <gaps>

## Specific questions

1. <question>
2. <question>

## Expected answer

Findings grouped by severity (high, medium, low), each with `file:line` and a
concrete fix; say explicitly when a severity has no findings. End with exactly
one line, as plain text:

VERDICT: APPROVE
or
VERDICT: CHANGES REQUESTED
