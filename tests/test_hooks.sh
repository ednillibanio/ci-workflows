#!/usr/bin/env bash

# @file test_hooks.sh
# @brief Tests .pre-commit-hooks.yaml hooks in disposable Git repositories.
# @description
#   Copies this repository working tree (tracked and untracked files, including uncommitted changes) to a temporary repository with its own commit because `pre-commit try-repo` requires HEAD. For each case, creates another temporary repository, stages files without committing, and runs the hook with `pre-commit try-repo`. Checks expected pass/fail; pre-commit errors fail the test. No network is used.
#
#   Requirements: git, tar, and pre-commit on PATH.
#
# @example
#   ./tests/test_hooks.sh

set -euo pipefail

SOURCE_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT

failures=0
cases=0

# Copy the working tree into a committed repository for try-repo.
HOOKS_REPO="${WORK_DIR}/hooks-repo"
mkdir -p "${HOOKS_REPO}"
git -C "${SOURCE_REPO}" ls-files -z --cached --others --exclude-standard |
  (cd "${SOURCE_REPO}" && tar -cf - --null -T -) | tar -xf - -C "${HOOKS_REPO}"
git -C "${HOOKS_REPO}" init -q
git -C "${HOOKS_REPO}" add -A
git -C "${HOOKS_REPO}" -c user.name=test -c user.email=test@example.invalid \
  commit -q -m "test: working tree copy"

# @description Create an empty Git repository and print its path.
# @arg $1 string Case name used in the directory name.
new_repo() {
  local dir="${WORK_DIR}/$1"
  mkdir -p "${dir}"
  git -C "${dir}" init -q
  echo "${dir}"
}

# @description Write a file in the repository and stage it with the requested mode.
# @arg $1 string Repository.
# @arg $2 string Repository-relative file path.
# @arg $3 string Index mode: 644 or 755.
# @arg $4 string Content.
add_file() {
  local repo="$1" path="$2" mode="$3" content="$4"
  mkdir -p "$(dirname "${repo}/${path}")"
  printf '%s\n' "${content}" >"${repo}/${path}"
  git -C "${repo}" add -- "${path}"
  if [[ "${mode}" == 755 ]]; then
    git -C "${repo}" update-index --chmod=+x -- "${path}"
  else
    git -C "${repo}" update-index --chmod=-x -- "${path}"
  fi
}

# @description Run a hook in the repository and compare the result with the expected one.
# @arg $1 string Case name.
# @arg $2 string Expected result: pass or fail.
# @arg $3 string Hook id.
# @arg $4 string Repository.
# @arg $5 string Optional text the hook output must contain.
expect() {
  local name="$1" want="$2" hook="$3" repo="$4" text="${5:-}" got
  cases=$((cases + 1))
  if (cd "${repo}" && pre-commit try-repo "${HOOKS_REPO}" "${hook}" --all-files) >"${WORK_DIR}/${name}.log" 2>&1; then
    got=pass
  elif grep -q -- "- hook id: ${hook}" "${WORK_DIR}/${name}.log"; then
    got=fail
  else
    got=error
  fi
  if [[ -n "${text}" && "${got}" == "${want}" ]] && ! grep -qF -- "${text}" "${WORK_DIR}/${name}.log"; then
    got="${got} without '${text}'"
  fi
  if [[ "${got}" == "${want}" ]]; then
    echo "[OK]   ${name}: ${hook} ${got}"
  else
    echo "[FAIL] ${name}: ${hook} ${got}, expected ${want}" >&2
    sed 's/^/       /' "${WORK_DIR}/${name}.log" >&2
    failures=$((failures + 1))
  fi
}

SHDOC_OK='#!/bin/sh

# @file run.sh
# @brief Run the app.
# @description
#   Example.
#
# @example
#   ./run.sh

set -eu
echo ok'

# --- sem-env ---------------------------------------------------------------------------------
r="$(new_repo env-root)"
add_file "${r}" .env 644 'SECRET=1'
expect env-root fail sem-env "${r}"

r="$(new_repo env-subdir)"
add_file "${r}" config/.env.local 644 'SECRET=1'
expect env-subdir fail sem-env "${r}"

r="$(new_repo env-link)"
add_file "${r}" config/real.txt 644 'SECRET=1'
ln -s config/real.txt "${r}/.env"
git -C "${r}" add -- .env
expect env-link fail sem-env "${r}"

r="$(new_repo env-example)"
add_file "${r}" .env.example 644 'SECRET='
add_file "${r}" README.md 644 '# app'
expect env-example pass sem-env "${r}"

r="$(new_repo env-prod-example)"
add_file "${r}" .env.prod.example 644 'PLACEHOLDER='
expect env-prod-example pass sem-env "${r}"

# --- check-exec-bit --------------------------------------------------------------------------
r="$(new_repo exec-missing-bit)"
add_file "${r}" docker/run.sh 644 "${SHDOC_OK}"
expect exec-missing-bit fail check-exec-bit "${r}" \
  "chmod +x docker/run.sh && git update-index --chmod=+x docker/run.sh"

# The printed remedy survives a later `git add`: chmod fixes the working tree, update-index the index.
r="$(new_repo exec-remedy-applied)"
add_file "${r}" docker/run.sh 644 "${SHDOC_OK}"
(cd "${r}" && chmod +x docker/run.sh && git update-index --chmod=+x docker/run.sh && git add -A)
expect exec-remedy-applied pass check-exec-bit "${r}"

r="$(new_repo exec-with-bit)"
add_file "${r}" docker/run.sh 755 "${SHDOC_OK}"
expect exec-with-bit pass check-exec-bit "${r}"

r="$(new_repo exec-lib-755)"
add_file "${r}" scripts/lib.sh 755 'f() {
  echo f
}'
expect exec-lib-755 fail check-exec-bit "${r}" \
  "chmod -x scripts/lib.sh && git update-index --chmod=-x scripts/lib.sh"

r="$(new_repo exec-exception)"
add_file "${r}" docker/run.sh 644 "${SHDOC_OK}"
add_file "${r}" scripts/ci/exec_bit_exceptions.txt 644 'docker/run.sh test reason'
expect exec-exception pass check-exec-bit "${r}"

r="$(new_repo exec-space-missing-bit)"
add_file "${r}" "docker/my run.sh" 644 "${SHDOC_OK}"
expect exec-space-missing-bit fail check-exec-bit "${r}" \
  "chmod +x docker/my\\ run.sh && git update-index --chmod=+x docker/my\\ run.sh"

r="$(new_repo exec-space-with-bit)"
add_file "${r}" "docker/my run.sh" 755 "${SHDOC_OK}"
expect exec-space-with-bit pass check-exec-bit "${r}"

r="$(new_repo exec-space-lib-755)"
add_file "${r}" "scripts/lib/my util.sh" 755 'f() {
  echo f
}'
expect exec-space-lib-755 fail check-exec-bit "${r}"

r="$(new_repo exec-no-shell)"
add_file "${r}" README.md 644 '# app'
expect exec-no-shell pass check-exec-bit "${r}"

# --- check-shdoc -----------------------------------------------------------------------------
r="$(new_repo shdoc-ok)"
add_file "${r}" run.sh 755 "${SHDOC_OK}"
expect shdoc-ok pass check-shdoc "${r}"

r="$(new_repo shdoc-no-header)"
add_file "${r}" run.sh 755 '#!/bin/sh
set -eu
echo ok'
expect shdoc-no-header fail check-shdoc "${r}"

r="$(new_repo shdoc-empty-file-tag)"
add_file "${r}" run.sh 755 "${SHDOC_OK/@file run.sh/@file}"
expect shdoc-empty-file-tag fail check-shdoc "${r}"

r="$(new_repo shdoc-tag-outside-header)"
add_file "${r}" run.sh 755 '#!/bin/sh

# @file run.sh
# @brief Run the app.
# @description
#   Example.

set -eu
# @example
#   ./run.sh'
expect shdoc-tag-outside-header fail check-shdoc "${r}"

r="$(new_repo shdoc-library)"
add_file "${r}" lib/util.sh 644 'f() {
  echo f
}'
expect shdoc-library pass check-shdoc "${r}"

if ((failures > 0)); then
  echo "[ERROR] ${failures} of ${cases} case(s) failed." >&2
  exit 1
fi
echo "[INFO] ${cases} case(s) passed."
