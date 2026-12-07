#!/usr/bin/env bash
# @file test_codex_review.sh
# @brief Offline tests of codex-review and install.sh (fake codex, no network).
# @description
#   Runs codex-review against a fake codex in PATH and throwaway git repos.
#   The fake codex reads its behaviour from a mode file (codex-review runs it
#   with an allowlisted environment, so FAKE_* variables would not reach it)
#   and dumps the environment it received. Covers: APPROVE, CHANGES
#   REQUESTED, missing verdict, verdict not on the last line or not exact, a
#   codex that changes the worktree, a failing codex, .agent-runs not ignored,
#   invalid arguments, brief on stdin, round numbering, credential filtering,
#   and install.sh run twice.
# @example
#   bash scripts/codex-review/test_codex_review.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REVIEW="${SCRIPT_DIR}/codex-review.sh"
INSTALL="${SCRIPT_DIR}/install.sh"
# Physical path: on macOS the temp dir sits behind the /var -> /private/var symlink.
WORK="$(cd "$(mktemp -d)" && pwd -P)"
trap 'rm -rf "${WORK}"' EXIT

PASSED=0
FAILED=0
pass() {
  echo "[PASS] $1"
  PASSED=$((PASSED + 1))
}
fail() {
  echo "[FAIL] $1"
  FAILED=$((FAILED + 1))
}
assert_eq() { if [[ "$2" == "$3" ]]; then pass "$1"; else fail "$1 (got '$2', want '$3')"; fi; }
assert_contains() { if [[ "$2" == *"$3"* ]]; then pass "$1"; else fail "$1 (missing '$3')"; fi; }
# Permission bits and inode plus mtime, with GNU stat (Linux) or BSD stat (macOS).
file_mode() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"; }
file_id() { stat -c '%i %Y' "$1" 2>/dev/null || stat -f '%i %m' "$1"; }
assert_not_contains() { if [[ "$2" != *"$3"* ]]; then pass "$1"; else fail "$1 (found '$3')"; fi; }

# --- fake codex ---------------------------------------------------------------
mkdir -p "${WORK}/bin"
cat >"${WORK}/bin/codex" <<FAKE
#!/usr/bin/env bash
set -euo pipefail
ctl="${WORK}"
FAKE
cat >>"${WORK}/bin/codex" <<'FAKE'
mode="$(cat "${ctl}/mode")"
env >"${ctl}/env.dump"
dir="" out=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -C) dir="$2"; shift 2 ;;
    -o) out="$2"; shift 2 ;;
    *) shift ;;
  esac
done
cat >"${ctl}/prompt.seen"
echo "fake codex: mode=${mode} dir=${dir}"
case "${mode}" in
  approve) printf 'No findings.\n\nVERDICT: APPROVE\n\n' >"${out}" ;;
  changes) printf 'high: a.sh:1 fix it\nVERDICT: CHANGES REQUESTED\n' >"${out}" ;;
  none) printf 'Looks fine to me.\n' >"${out}" ;;
  notlast) printf 'VERDICT: APPROVE\nOne more thought.\n' >"${out}" ;;
  bold) printf '**VERDICT: APPROVE**\n' >"${out}" ;;
  trailing) printf 'VERDICT: APPROVE  \n' >"${out}" ;;
  crlf) printf 'No findings.\r\nVERDICT: CHANGES REQUESTED\r\n' >"${out}" ;;
  mutate) touch "${dir}/sneaky.txt"; printf 'VERDICT: APPROVE\n' >"${out}" ;;
  editdirty) echo "more" >>"${dir}/a.sh"; printf 'VERDICT: APPROVE\n' >"${out}" ;;
  edituntracked) echo "more" >>"${dir}/notes.txt"; printf 'VERDICT: APPROVE\n' >"${out}" ;;
  stage) git -C "${dir}" add a.sh; printf 'VERDICT: APPROVE\n' >"${out}" ;;
  flag) git -C "${dir}" update-index --assume-unchanged a.sh; printf 'VERDICT: APPROVE\n' >"${out}" ;;
  relink) ln -sfn b.txt "${dir}/link"; printf 'VERDICT: APPROVE\n' >"${out}" ;;
  chmodx) chmod +x "${dir}/a.txt"; printf 'VERDICT: APPROVE\n' >"${out}" ;;
  fail) echo "boom" >&2; exit 7 ;;
  noanswer) : ;;
esac
FAKE
chmod +x "${WORK}/bin/codex"
export PATH="${WORK}/bin:${PATH}"

# --- throwaway repos ----------------------------------------------------------
new_repo() {
  local dir="$1" ignore="$2"
  git init -q -b main "${dir}"
  git -C "${dir}" config user.email test@example.invalid
  git -C "${dir}" config user.name test
  if [[ "${ignore}" == "yes" ]]; then echo "/.agent-runs/" >"${dir}/.gitignore"; else : >"${dir}/.gitignore"; fi
  echo "echo hi" >"${dir}/a.sh"
  git -C "${dir}" add -A
  git -C "${dir}" commit -qm init
  git -C "${dir}" checkout -qb feature/x
  echo "echo bye" >>"${dir}/a.sh"
  git -C "${dir}" commit -qam change
}
REPO="${WORK}/repo"
new_repo "${REPO}" yes
echo "Review a.sh." >"${WORK}/brief.md"
RECORDS="${REPO}/.agent-runs/codex-reviews"

# run <mode> <args...>: sets RC and OUT
run() {
  echo "$1" >"${WORK}/mode"
  shift
  RC=0
  OUT="$("${REVIEW}" "$@" 2>&1 </dev/null)" || RC=$?
}

# --- APPROVE ------------------------------------------------------------------
export GH_TOKEN="ghp-test-secret" TF_VAR_password="tf-test-secret" AWS_SECRET_ACCESS_KEY="aws-test-secret"
run approve --cd "${REPO}" --brief "${WORK}/brief.md" --topic t1
assert_eq "approve: exit 0" "${RC}" "0"
assert_contains "approve: verdict logged" "${OUT}" "[INFO] VERDICT: APPROVE"
shopt -s nullglob
files=("${RECORDS}"/*-t1-001.brief.md "${RECORDS}"/*-t1-001.log "${RECORDS}"/*-t1-001.md)
assert_eq "approve: brief, log and answer saved" "${#files[@]}" "3"
prompt="$(cat "${WORK}/prompt.seen")"
assert_contains "approve: preamble names the base" "${prompt}" "base main ("
assert_contains "approve: preamble asks for the verdict" "${prompt}" "VERDICT: CHANGES REQUESTED"
assert_contains "approve: scope includes uncommitted changes" "${prompt}" "git diff HEAD"
assert_contains "approve: brief appended" "${prompt}" "Review a.sh."
assert_contains "approve: codex ran in the worktree" "$(cat "${RECORDS}"/*-t1-001.log)" "dir=${REPO}"
dump="$(cat "${WORK}/env.dump")"
assert_not_contains "env: GH_TOKEN dropped" "${dump}" "ghp-test-secret"
assert_not_contains "env: TF_VAR_* dropped" "${dump}" "tf-test-secret"
assert_not_contains "env: AWS_* dropped" "${dump}" "aws-test-secret"
assert_contains "env: HOME kept" "${dump}" "HOME=${HOME}"
assert_eq "approve: worktree still clean" "$(git -C "${REPO}" status --porcelain)" ""
assert_eq "records: private mode" "$(file_mode "${files[0]}")" "600"
unset GH_TOKEN TF_VAR_password AWS_SECRET_ACCESS_KEY

# --- second round, default topic, brief on stdin -------------------------------
run approve --cd "${REPO}" --brief "${WORK}/brief.md" --topic t1
r2=("${RECORDS}"/*-t1-002.md)
assert_eq "round: second run is 002" "${#r2[@]}" "1"
echo approve >"${WORK}/mode"
RC=0
OUT="$("${REVIEW}" --cd="${REPO}" <"${WORK}/brief.md" 2>&1)" || RC=$?
assert_eq "stdin: exit 0" "${RC}" "0"
d=("${RECORDS}"/*-feature-x-001.md)
assert_eq "stdin: default topic from branch" "${#d[@]}" "1"
assert_contains "stdin: brief read" "$(cat "${WORK}/prompt.seen")" "Review a.sh."

# --- verdicts -------------------------------------------------------------------
run changes --cd "${REPO}" --brief "${WORK}/brief.md" --topic t2
assert_eq "changes: exit 2" "${RC}" "2"
assert_contains "changes: verdict logged" "${OUT}" "VERDICT: CHANGES REQUESTED"
run none --cd "${REPO}" --brief "${WORK}/brief.md" --topic t3
assert_eq "no verdict: exit 4" "${RC}" "4"
assert_contains "no verdict: error" "${OUT}" "[ERROR] No verdict line"
run notlast --cd "${REPO}" --brief "${WORK}/brief.md" --topic t4
assert_eq "verdict not last: exit 4" "${RC}" "4"
run bold --cd "${REPO}" --brief "${WORK}/brief.md" --topic t5
assert_eq "formatted verdict: exit 4" "${RC}" "4"
run trailing --cd "${REPO}" --brief "${WORK}/brief.md" --topic t5b
assert_eq "verdict with trailing spaces: exit 4" "${RC}" "4"
run crlf --cd "${REPO}" --brief "${WORK}/brief.md" --topic t5c
assert_eq "CRLF answer: verdict read (exit 2)" "${RC}" "2"

# --- codex failures ---------------------------------------------------------------
run fail --cd "${REPO}" --brief "${WORK}/brief.md" --topic t6
assert_eq "codex fails: exit 5" "${RC}" "5"
assert_contains "codex fails: log kept" "$(cat "${RECORDS}"/*-t6-001.log)" "boom"
run mutate --cd "${REPO}" --brief "${WORK}/brief.md" --topic t7
assert_eq "worktree changed: exit 3" "${RC}" "3"
assert_contains "worktree changed: error" "${OUT}" "Worktree changed"
rm -f "${REPO}/sneaky.txt"

# A worktree that is already dirty: status alone would not see these changes.
echo "dirty" >>"${REPO}/a.sh"
echo "draft" >"${REPO}/notes.txt"
run approve --cd "${REPO}" --brief "${WORK}/brief.md" --topic t8
assert_eq "dirty worktree, untouched: exit 0" "${RC}" "0"
run editdirty --cd "${REPO}" --brief "${WORK}/brief.md" --topic t8
assert_eq "edit to a modified file: exit 3" "${RC}" "3"
run edituntracked --cd "${REPO}" --brief "${WORK}/brief.md" --topic t8
assert_eq "edit to an untracked file: exit 3" "${RC}" "3"
run stage --cd "${REPO}" --brief "${WORK}/brief.md" --topic t8
assert_eq "staging a file: exit 3" "${RC}" "3"
git -C "${REPO}" reset -q --hard

# Index flags and untracked symlinks, including a dangling one.
run flag --cd "${REPO}" --brief "${WORK}/brief.md" --topic t11
assert_eq "index flag changed: exit 3" "${RC}" "3"
git -C "${REPO}" update-index --no-assume-unchanged a.sh
echo same >"${REPO}/a.txt"
echo same >"${REPO}/b.txt"
ln -s a.txt "${REPO}/link"
ln -s missing "${REPO}/dangling"
run approve --cd "${REPO}" --brief "${WORK}/brief.md" --topic t11
assert_eq "dangling symlink: exit 0" "${RC}" "0"
run relink --cd "${REPO}" --brief "${WORK}/brief.md" --topic t11
assert_eq "symlink retargeted to identical content: exit 3" "${RC}" "3"
run chmodx --cd "${REPO}" --brief "${WORK}/brief.md" --topic t11
assert_eq "untracked file made executable: exit 3" "${RC}" "3"
rm -f "${REPO}/a.txt" "${REPO}/b.txt" "${REPO}/link" "${REPO}/dangling"
rm -f "${REPO}/notes.txt"

# --- preconditions ------------------------------------------------------------------
NOIGN="${WORK}/noign"
new_repo "${NOIGN}" no
run approve --cd "${NOIGN}" --brief "${WORK}/brief.md"
assert_eq "not ignored: exit 1" "${RC}" "1"
assert_contains "not ignored: error" "${OUT}" ".agent-runs/ is not ignored"
assert_eq "not ignored: nothing written" "$(find "${NOIGN}" -path '*/.agent-runs' | wc -l | tr -d ' ')" "0"

run approve --brief "${WORK}/brief.md"
assert_eq "missing --cd: exit 1" "${RC}" "1"
run approve --cd "${REPO}" --bogus
assert_eq "unknown flag: exit 1" "${RC}" "1"
assert_contains "unknown flag: error" "${OUT}" "Unknown argument: --bogus"
run approve --cd "${REPO}" --brief
assert_eq "flag without value: exit 1" "${RC}" "1"
run approve --cd "${WORK}/nope" --brief "${WORK}/brief.md"
assert_eq "missing worktree: exit 1" "${RC}" "1"
run approve --cd "${WORK}" --brief "${WORK}/brief.md"
assert_eq "not a git repo: exit 1" "${RC}" "1"
run approve --cd "${REPO}" --brief "${WORK}/missing.md"
assert_eq "missing brief: exit 1" "${RC}" "1"
run approve --cd "${REPO}"
assert_eq "empty brief on stdin: exit 1" "${RC}" "1"
assert_contains "empty brief on stdin: error" "${OUT}" "Brief on stdin is empty"
# Records of topic "x-t9" must not advance the rounds of topic "t9".
run approve --cd "${REPO}" --brief "${WORK}/brief.md" --topic x-t9
run approve --cd "${REPO}" --brief "${WORK}/brief.md" --topic t9
r9=("${RECORDS}"/*-t9-001.md)
assert_eq "round: suffix topic counted apart" "${#r9[@]}" "2"
run noanswer --cd "${REPO}" --brief "${WORK}/brief.md" --topic t10
assert_eq "no answer: exit 4" "${RC}" "4"
assert_contains "no answer: error" "${OUT}" "Codex wrote no answer"
run approve --cd "${REPO}" --brief "${WORK}/brief.md" --base no-such-ref
assert_eq "unknown base: exit 1" "${RC}" "1"
run approve --help
assert_eq "help: exit 0" "${RC}" "0"
assert_contains "help: usage" "${OUT}" "Usage: codex-review --cd"

# --- install.sh -----------------------------------------------------------------------
DEST="${WORK}/dest"
RC=0
OUT="$("${INSTALL}" --install-dir="${DEST}" --dry-run 2>&1)" || RC=$?
assert_eq "install dry-run: exit 0" "${RC}" "0"
assert_eq "install dry-run: nothing written" "$([[ -e "${DEST}" ]] && echo yes || echo no)" "no"
RC=0
OUT="$("${INSTALL}" --install-dir="${DEST}" 2>&1)" || RC=$?
assert_eq "install 1st: exit 0" "${RC}" "0"
assert_contains "install 1st: installed" "${OUT}" "Installing ${DEST}/codex-review"
assert_eq "install 1st: identical copy" "$(cmp -s "${REVIEW}" "${DEST}/codex-review" && echo same)" "same"
assert_eq "install 1st: mode 755" "$(file_mode "${DEST}/codex-review")" "755"
before="$(file_id "${DEST}/codex-review")"
sleep 1
RC=0
OUT="$("${INSTALL}" --install-dir="${DEST}" 2>&1)" || RC=$?
assert_eq "install 2nd: exit 0" "${RC}" "0"
assert_contains "install 2nd: nothing to do" "${OUT}" "Nothing to do"
assert_contains "install 2nd: still warns about PATH" "${OUT}" "is not on PATH"
assert_eq "install 2nd: file untouched" "$(file_id "${DEST}/codex-review")" "${before}"
echo "# stale" >>"${DEST}/codex-review"
RC=0
OUT="$("${INSTALL}" --install-dir="${DEST}" 2>&1)" || RC=$?
assert_contains "install drift: updated" "${OUT}" "Updating ${DEST}/codex-review"
assert_eq "install drift: identical again" "$(cmp -s "${REVIEW}" "${DEST}/codex-review" && echo same)" "same"
RC=0
OUT="$("${INSTALL}" --install-dir "${WORK}/dest2" 2>&1)" || RC=$?
assert_eq "install, space-separated dir: exit 0" "${RC}" "0"
assert_eq "install, space-separated dir: installed" "$([[ -x "${WORK}/dest2/codex-review" ]] && echo yes)" "yes"
RC=0
OUT="$("${INSTALL}" --bogus 2>&1)" || RC=$?
assert_eq "install unknown flag: exit 1" "${RC}" "1"

echo
echo "passed=${PASSED} failed=${FAILED}"
[[ "${FAILED}" -eq 0 ]]
