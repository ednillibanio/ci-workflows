# Stage 01: agent instructions

Iteration: [001](README.md). Pull request: #11. Branch: `docs/10-agent-instructions`.

## Scope

Rewrite the agent instructions from the base `AGENTS.md` (role, file map, commands, CI checks,
versioning, workflow, review, approvals, limits), add `CLAUDE.md` importing them, a short
`CONTRIBUTING.md`, and the `iterations/` structure with its README, backlog and templates. Tracked by
#10.

## Changes

- `AGENTS.md`: rewritten in English from the base at `edd60ec`. Organization references, the
  catalogs and the base-specific review tooling were removed; the file map, checks and versioning
  now describe this repository's hooks and reusable workflows. New sections: approvals (iteration
  agreements and what stays with the maintainer) and the required-check names in the ruleset.
- `CLAUDE.md`: imports `AGENTS.md`, as in the base.
- `CONTRIBUTING.md`: short contributor guide that points to `AGENTS.md`.
- `iterations/`: README (layout and flow), `BACKLOG.md`, templates for an iteration and a stage,
  and this iteration's README and stage record.
- `PROVENANCE.md`: records the base revision for `AGENTS.md` and `CLAUDE.md`.

The CI-checks table describes the checks as they are before stage 02; stage 02 updates it with the
split CI.

## Validation

| Command | Result |
| --- | --- |
| `./tests/test_hooks.sh` | 18 cases passed |
| `pre-commit run --all-files` | passed (current configuration: `sem-env`, `check-exec-bit`, `check-shdoc`, `test-hooks`) |
| CI on the pull request | `hygiene` green |

Markdown lint and link checks arrive in stage 02, which runs them on these files too.

## Review

Full diff read against the iteration branch. Checked: English only; no secrets or internal data; no
organization names outside `PROVENANCE.md` and the link to the base; file map paths exist; commands
match `README.md` and the operator guide. The `technical-documentation` skill was not run in this
stage; stage 02 lints every Markdown file.

## Follow-ups

None.
