#!/usr/bin/env bash
# @file codex-review.sh
# @brief Ask Codex for a read-only review of a git worktree, driven by a brief.
# @description
#   Installed as `codex-review` (see install.sh).
#
#   Codex reviews, audits and suggests; it never edits. This wrapper enforces
#   that and makes the result machine-checkable:
#
#   - codex exec runs with --sandbox read-only in the worktree, with an
#     allowlisted environment (no GitHub tokens and no cloud or
#     infrastructure credentials reach Codex);
#   - HEAD, `git status --porcelain`, the index and its flags, tracked
#     changes and untracked files (symlinks by target) are compared before and
#     after the run; any change there fails the review (exit 3). This is a
#     backstop to the read-only sandbox, with the limits listed at snapshot();
#   - a fixed preamble (read-only rules, base/HEAD, finding format, verdict
#     line) is prepended to the brief;
#   - the last non-empty line of the answer must be exactly
#     "VERDICT: APPROVE" or "VERDICT: CHANGES REQUESTED".
#
#   The prompt sent, the Codex log and the answer are saved under
#   <worktree>/.agent-runs/codex-reviews/<YYYYMMDD_HHMMSS>-<topic>-NNN.{brief.md,log,md},
#   where NNN is the review round for that topic. The script refuses to run
#   when .agent-runs/ is not ignored by the worktree's git.
#
#   Exit codes: 0 APPROVE, 1 usage or precondition error, 2 CHANGES
#   REQUESTED, 3 worktree changed during the review, 4 missing or invalid
#   verdict, 5 codex exec failed.
#
# @arg --cd string Worktree to review (required).
# @arg --brief string File with the review brief (default: read from stdin).
# @arg --topic string Short name for the saved records (default: current branch).
# @arg --base string Base ref the change is compared against (default: main).
# @flag --help,-h Show usage information.
#
# @example
#   codex-review --cd ~/work/my-app --brief /tmp/brief.md --topic issue-42
# @example
#   codex-review --cd . --base origin/main <brief.md

set -euo pipefail

readonly EXIT_APPROVE=0
readonly EXIT_USAGE=1
readonly EXIT_CHANGES=2
readonly EXIT_TREE_CHANGED=3
readonly EXIT_NO_VERDICT=4
readonly EXIT_CODEX_FAILED=5

readonly VERDICT_APPROVE="VERDICT: APPROVE"
readonly VERDICT_CHANGES="VERDICT: CHANGES REQUESTED"
readonly RECORD_SUBDIR=".agent-runs/codex-reviews"

# Only these variables reach Codex. Everything else (GH_TOKEN, GITHUB_TOKEN,
# TF_VAR_*, cloud and infrastructure credentials) is dropped.
readonly ENV_ALLOWLIST=(
  HOME PATH USER LOGNAME SHELL TERM TMPDIR LANG LC_ALL LC_CTYPE
  XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME
  CODEX_HOME CODEX_API_KEY OPENAI_API_KEY OPENAI_BASE_URL
  HTTP_PROXY HTTPS_PROXY NO_PROXY http_proxy https_proxy no_proxy
  SSL_CERT_FILE SSL_CERT_DIR
)

WORKTREE=""
BRIEF=""
TOPIC=""
BASE="main"
BRIEF_TEXT=""

log_info() { echo "[INFO] $*"; }
log_error() { echo "[ERROR] $*" >&2; }
die() {
  log_error "$1"
  exit "${2:-${EXIT_USAGE}}"
}

usage() {
  cat <<EOF
Usage: codex-review --cd <worktree> [options] [<brief.md]

Ask Codex for a read-only review of a git worktree.

Options:
      --cd <dir>        worktree to review (required)
      --brief <file>    review brief (default: read from stdin)
      --topic <name>    short name for the saved records (default: current branch)
      --base <ref>      base ref the change is compared against (default: ${BASE})
  -h, --help            show this help

Records: <worktree>/${RECORD_SUBDIR}/<YYYYMMDD_HHMMSS>-<topic>-NNN.{brief.md,log,md}

Exit codes:
  ${EXIT_APPROVE}  ${VERDICT_APPROVE}
  ${EXIT_USAGE}  usage or precondition error
  ${EXIT_CHANGES}  ${VERDICT_CHANGES}
  ${EXIT_TREE_CHANGED}  worktree changed during the review
  ${EXIT_NO_VERDICT}  missing or invalid verdict line
  ${EXIT_CODEX_FAILED}  codex exec failed
EOF
}

# Fail unless the flag in $1 is followed by a non-empty value.
need_value() {
  [[ $# -ge 2 && -n "$2" ]] || die "Missing value for $1"
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --cd=* | --brief=* | --topic=* | --base=*)
        local name="${1%%=*}"
        set -- "${name}" "${1#*=}" "${@:2}"
        continue
        ;;
      --cd)
        need_value "$@"
        WORKTREE="$2"
        shift 2
        ;;
      --brief)
        need_value "$@"
        BRIEF="$2"
        shift 2
        ;;
      --topic)
        need_value "$@"
        TOPIC="$2"
        shift 2
        ;;
      --base)
        need_value "$@"
        BASE="$2"
        shift 2
        ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        usage >&2
        die "Unknown argument: $1"
        ;;
    esac
  done
}

validate_args() {
  [[ -n "${WORKTREE}" ]] || {
    usage >&2
    die "--cd is required."
  }
  [[ -d "${WORKTREE}" ]] || die "Worktree not found: ${WORKTREE}"
  WORKTREE="$(git -C "${WORKTREE}" rev-parse --show-toplevel 2>/dev/null)" ||
    die "Not a git worktree: ${WORKTREE}"

  if [[ -n "${BRIEF}" ]]; then
    [[ -f "${BRIEF}" && -s "${BRIEF}" ]] || die "Brief file missing or empty: ${BRIEF}"
  elif [[ -t 0 ]]; then
    die "No brief: pass --brief <file> or pipe the brief on stdin."
  else
    BRIEF_TEXT="$(cat)"
    [[ -n "${BRIEF_TEXT//[[:space:]]/}" ]] || die "Brief on stdin is empty."
  fi

  command -v codex >/dev/null 2>&1 || die "codex is not on PATH."

  if ! git -C "${WORKTREE}" rev-parse --verify --quiet "${BASE}^{commit}" >/dev/null; then
    if git -C "${WORKTREE}" rev-parse --verify --quiet "origin/${BASE}^{commit}" >/dev/null; then
      log_info "Base '${BASE}' not found locally; using origin/${BASE}."
      BASE="origin/${BASE}"
    else
      die "Base ref not found in ${WORKTREE}: ${BASE}"
    fi
  fi

  if [[ -z "${TOPIC}" ]]; then
    TOPIC="$(git -C "${WORKTREE}" rev-parse --abbrev-ref HEAD)"
    [[ "${TOPIC}" != "HEAD" ]] || TOPIC="review"
  fi
  TOPIC="$(printf '%s' "${TOPIC}" | tr -c 'A-Za-z0-9._-' '-')"

  git -C "${WORKTREE}" check-ignore -q "${RECORD_SUBDIR}/probe.md" ||
    die ".agent-runs/ is not ignored by git in ${WORKTREE}; add '/.agent-runs/' to its .gitignore."
}

# State of the worktree: HEAD, status, index entries and their flags, the
# staged and unstaged diffs, and each untracked, non-ignored path. Hashing the
# diffs catches a new edit to a file that was already modified, which status
# alone misses. The read-only sandbox is the main guard; this check is a
# backstop. Not covered: ignored files, the contents of submodules, edits to
# files flagged assume-unchanged or skip-worktree, and symlink targets that
# differ only in trailing newlines.
snapshot() {
  git -C "${WORKTREE}" rev-parse HEAD
  git -C "${WORKTREE}" status --porcelain --untracked-files=all
  git -C "${WORKTREE}" ls-files --stage | git hash-object --stdin
  git -C "${WORKTREE}" ls-files -v | git hash-object --stdin
  git -C "${WORKTREE}" diff --cached --binary | git hash-object --stdin
  git -C "${WORKTREE}" diff --binary | git hash-object --stdin
  untracked_state | git hash-object --stdin
}

# One line per untracked, non-ignored path: a symlink by its target (never
# followed, so a dangling link is fine), a file by its exec bit and content
# hash.
untracked_state() {
  local path
  while IFS= read -r -d '' path; do
    if [[ -L "${WORKTREE}/${path}" ]]; then
      printf 'link %s -> %s\n' "${path}" "$(readlink "${WORKTREE}/${path}")"
    else
      local mode="644"
      [[ -x "${WORKTREE}/${path}" ]] && mode="755"
      printf 'file %s %s %s\n' "${mode}" "${path}" "$(git -C "${WORKTREE}" hash-object -- "${path}")"
    fi
  done < <(git -C "${WORKTREE}" ls-files -z --others --exclude-standard)
}

# Next review round for TOPIC: highest existing NNN + 1.
next_round() {
  local dir="$1" max=0 f n
  # Anchor on the full stamp so that topic "x" does not count rounds of "y-x".
  # The stamp is YYYYMMDD_HHMMSS.
  for f in "${dir}"/[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_[0-9][0-9][0-9][0-9][0-9][0-9]-"${TOPIC}"-[0-9][0-9][0-9].brief.md; do
    [[ -e "${f}" ]] || continue
    n="${f%.brief.md}"
    n="${n##*-}"
    ((10#${n} > max)) && max=$((10#${n}))
  done
  printf '%03d\n' $((max + 1))
}

write_prompt() {
  local out="$1" branch head base_sha
  branch="$(git -C "${WORKTREE}" rev-parse --abbrev-ref HEAD)"
  head="$(git -C "${WORKTREE}" rev-parse --short HEAD)"
  base_sha="$(git -C "${WORKTREE}" rev-parse --short "${BASE}")"
  {
    cat <<EOF
You are an independent, read-only reviewer of this git worktree.

Rules:
- Do not create, edit or delete files. Do not run git commit, stash,
  checkout, reset, add or any command that changes the working tree. HEAD,
  the index and the working tree are compared after the run; any change fails
  the review.
- The sandbox has no network: GitHub issues and pull requests are not
  reachable. Rely on the brief for that context.

Target: branch ${branch}, HEAD ${head}, base ${BASE} (${base_sha}).
Changes under review: \`git log ${BASE}..HEAD\` and \`git diff ${BASE}...HEAD\`,
plus any uncommitted changes (\`git status\`, \`git diff HEAD\` and untracked
files), unless the brief narrows the scope.

Answer format:
- Findings grouped by severity (high, medium, low), each with file:line and a
  concrete fix. Say so explicitly when there are no findings.
- Use CHANGES REQUESTED when any high or medium finding needs a change
  before merge; otherwise APPROVE.
- The last non-empty line of the answer must be exactly one of these, as
  plain text with no formatting:
${VERDICT_APPROVE}
${VERDICT_CHANGES}

--- Brief ---

EOF
    if [[ -n "${BRIEF}" ]]; then cat "${BRIEF}"; else printf '%s\n' "${BRIEF_TEXT}"; fi
  } >"${out}"
}

# Prints the last non-empty line of a file, unmodified except for one
# trailing CR (CRLF answers); whitespace-only lines count as empty.
last_line() {
  awk '{ sub(/\r$/, "") } NF { line = $0 } END { print line }' "$1"
}

run_codex() {
  local prompt="$1" answer="$2" log="$3" codex_bin var
  local -a env_args=()
  codex_bin="$(command -v codex)"
  for var in "${ENV_ALLOWLIST[@]}"; do
    [[ -n "${!var+x}" ]] && env_args+=("${var}=${!var}")
  done
  # The +-expansion keeps an empty array safe under set -u in Bash < 4.4.
  env -i ${env_args[@]+"${env_args[@]}"} "${codex_bin}" exec --sandbox read-only \
    -C "${WORKTREE}" --ephemeral -o "${answer}" - <"${prompt}" >"${log}" 2>&1
}

main() {
  parse_args "$@"
  validate_args

  local dir stamp round base_name prompt log answer before rc=0 verdict
  dir="${WORKTREE}/${RECORD_SUBDIR}"
  umask 077
  mkdir -p "${dir}"
  stamp="$(date +%Y%m%d_%H%M%S)"
  round="$(next_round "${dir}")"
  base_name="${dir}/${stamp}-${TOPIC}-${round}"
  prompt="${base_name}.brief.md"
  log="${base_name}.log"
  answer="${base_name}.md"

  write_prompt "${prompt}"
  log_info "Codex review of ${WORKTREE} (topic ${TOPIC}, round ${round}, base ${BASE})"

  before="$(snapshot)"
  run_codex "${prompt}" "${answer}" "${log}" || rc=$?

  if [[ "$(snapshot)" != "${before}" ]]; then
    die "Worktree changed during the Codex review: ${WORKTREE}" "${EXIT_TREE_CHANGED}"
  fi
  if [[ "${rc}" -ne 0 ]]; then
    die "codex exec failed (rc=${rc}); log: ${log}" "${EXIT_CODEX_FAILED}"
  fi
  [[ -s "${answer}" ]] || die "Codex wrote no answer; log: ${log}" "${EXIT_NO_VERDICT}"

  log_info "brief: ${prompt}"
  log_info "log: ${log}"
  log_info "answer: ${answer}"

  verdict="$(last_line "${answer}")"
  case "${verdict}" in
    "${VERDICT_APPROVE}")
      log_info "${verdict}"
      exit "${EXIT_APPROVE}"
      ;;
    "${VERDICT_CHANGES}")
      log_info "${verdict}"
      exit "${EXIT_CHANGES}"
      ;;
    *)
      die "No verdict line at the end of the answer (got: '${verdict}')." "${EXIT_NO_VERDICT}"
      ;;
  esac
}

main "$@"
