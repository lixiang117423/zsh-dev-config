#!/usr/bin/env bash
# zsh-dev-config — 跨设备 zsh 函数一致性 bootstrap
set -uo pipefail

REPO_ROOT="${REPO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
export REPO_ROOT

# shellcheck source=lib/common.sh
. "$REPO_ROOT/lib/common.sh"
# shellcheck source=lib/commands.sh
. "$REPO_ROOT/lib/commands.sh"

main() {
  local cmd="${1:-}"
  [[ -n "$cmd" ]] || { usage >&2; return 2; }
  case "$cmd" in
    apply)  shift || true; cmd_apply  "$@" ;;
    export) shift || true; cmd_export "$@" ;;
    check)  shift || true; cmd_check  "$@" ;;
    push)   shift || true; cmd_push   "$@" ;;
    help|-h|--help) usage ;;
    *) err "未知命令: $cmd"; usage >&2; return 2 ;;
  esac
}

main "$@"
