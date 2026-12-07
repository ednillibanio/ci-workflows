# Contributing

This repository publishes pre-commit hooks and reusable GitHub Actions workflows that other
repositories pin, so every change is a change to a public contract. The full rules are in
[`AGENTS.md`](AGENTS.md); this is the short version.

1. Open or pick an issue that states the expected outcome.
2. Branch from `main` as `<type>/<issue>-<topic>`, with a Conventional Commit type (`feat`, `fix`,
   `refactor`, `test`, `docs`, `ci`, `build`, `chore`).
3. Install the hooks once per clone with `pre-commit install`. Before pushing, run:

   ```bash
   ./tests/test_hooks.sh
   pre-commit run --all-files
   ```

4. Open a pull request whose title follows Conventional Commits. Describe what changed, why, how
   you tested it, and reference the issue.
5. Pin actions by full commit SHA with a version comment, and grant workflows only the permissions
   they need. Never pass secrets to code from an untrusted pull request.

Write in English. Do not add secrets or internal data: the repository is public. The maintainer
merges into `main` and creates release tags.
