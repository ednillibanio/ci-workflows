# Personal CI workflows

Reusable pre-commit hooks and GitHub Actions workflows for personal application repositories maintained by ednillibanio. The repository is public and must not contain secrets, internal organization data, or organization-specific infrastructure details.

The first release, `v0.1.0`, provides `sem-env`, `check-exec-bit`, and `check-shdoc`. The repository also provides reusable GitHub Actions workflows. Pin hook consumers to a SemVer tag and workflow consumers to a full commit SHA: `5f600f1e41518ce9cf51092a33e81e4248401795` or a later reviewed commit on `main`. The secret-scan caller job must grant `pull-requests: read`; see the [migration notes](docs/operator-guide.md#migration-notes).

See [operator guide](docs/operator-guide.md) for installation, validation, release and troubleshooting instructions. See [provenance](PROVENANCE.md) for source material and adaptation notes.

Licensed under Apache License 2.0; see [LICENSE](LICENSE).
