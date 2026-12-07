#!/usr/bin/env bash
# @file install.sh
# @brief Install the codex-review helper in an idempotent way.
# @description
#   Copies scripts/codex-review/codex-review.sh from this checkout into the
#   install directory (default ~/.local/bin) as `codex-review`, mode 0755.
#   Nothing is changed when the installed file is already identical. No
#   sudo: the helper is per-user.
#
# @arg --install-dir string Target directory (default: ~/.local/bin).
# @flag --dry-run Print planned actions without executing.
# @flag --help,-h Show usage information.
#
# @example
#   ./scripts/codex-review/install.sh
# @example
#   ./scripts/codex-review/install.sh --install-dir=/tmp/bin --dry-run

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SOURCE="${SCRIPT_DIR}/codex-review.sh"
INSTALL_DIR="${INSTALL_DIR:-${HOME}/.local/bin}"
DRY_RUN="false"

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Options:
      --install-dir <dir>  install directory (default: ${INSTALL_DIR})
      --dry-run            print actions without executing
  -h, --help               show this help
EOF
}

log_info() { echo "[INFO] $*"; }
log_warn() { echo "[WARN] $*" >&2; }
log_error() { echo "[ERROR] $*" >&2; }
die() {
  log_error "$*"
  exit 1
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --install-dir=*)
        INSTALL_DIR="${1#*=}"
        shift
        ;;
      --install-dir)
        [[ $# -ge 2 && -n "$2" ]] || die "Missing value for --install-dir"
        INSTALL_DIR="$2"
        shift 2
        ;;
      --dry-run)
        DRY_RUN="true"
        shift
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
  [[ -n "${INSTALL_DIR}" ]] || die "--install-dir must not be empty."
  [[ -f "${SOURCE}" ]] || die "Source not found: ${SOURCE}"
}

run_cmd() {
  if [[ "${DRY_RUN}" == "true" ]]; then
    echo "[DRY-RUN] $*"
    return 0
  fi
  "$@"
}

# Warn, without failing, when the install directory or codex is not on PATH.
warn_environment() {
  case ":${PATH}:" in
    *":${INSTALL_DIR}:"*) ;;
    *) log_warn "${INSTALL_DIR} is not on PATH." ;;
  esac
  command -v codex >/dev/null 2>&1 || log_warn "codex is not on PATH; codex-review needs it at run time."
}

main() {
  parse_args "$@"
  validate_args

  local target="${INSTALL_DIR}/codex-review"
  if [[ -x "${target}" ]] && cmp -s "${SOURCE}" "${target}"; then
    log_info "codex-review already up to date at ${target}. Nothing to do."
    warn_environment
    exit 0
  fi

  if [[ -e "${target}" ]]; then
    log_info "Updating ${target}"
  else
    log_info "Installing ${target}"
  fi
  run_cmd mkdir -p "${INSTALL_DIR}"
  run_cmd install -m 0755 "${SOURCE}" "${target}"

  if [[ "${DRY_RUN}" == "false" ]]; then
    cmp -s "${SOURCE}" "${target}" || die "Install failed: ${target} differs from ${SOURCE}."
    log_info "codex-review installed: ${target}"
  fi
  warn_environment
}

main "$@"
