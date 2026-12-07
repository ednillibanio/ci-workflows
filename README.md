# Personal CI workflows

Reusable pre-commit hooks and GitHub Actions workflows for personal application repositories maintained by ednillibanio. The repository is public and must not contain secrets, internal organization data, or organization-specific infrastructure details.

It provides the hooks `sem-env`, `check-exec-bit`, and `check-shdoc`, and reusable GitHub Actions workflows. Pin hook consumers to a SemVer tag and workflow consumers to the full commit SHA of a tag. The operator guide lists the [current pins](docs/operator-guide.md#current-pins) and, in its [migration notes](docs/operator-guide.md#migration-notes), the caller changes each upgrade needs, such as `pull-requests: read` on the secret-scan caller job.

It also hosts [`codex-review`](scripts/codex-review/README.md), a helper that asks Codex for a read-only review of a Git worktree and returns a verdict; install it from a checkout with `scripts/codex-review/install.sh`.

See [operator guide](docs/operator-guide.md) for installation, validation, release and troubleshooting instructions. See [provenance](PROVENANCE.md) for source material and adaptation notes.

Licensed under Apache License 2.0; see [LICENSE](LICENSE).
