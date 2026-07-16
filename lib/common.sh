# lib/common.sh — 常量、日志、共享助手（由 setup.sh 在设好 REPO_ROOT 后 source）

log()  { printf '%s\n' "$*"; }
warn() { printf '⚠ %s\n' "$*" >&2; }
err()  { printf '✗ %s\n' "$*" >&2; }

# 可移植地取文件权限的八进制字符串（Mac: stat -f %Lp ; Linux: stat -c %a）
file_mode() {
  { stat -f '%Lp' "$1" 2>/dev/null || stat -c '%a' "$1" 2>/dev/null; } | head -1
}

# 覆盖式安装单文件：建父目录 → cp → chmod
install_file() {
  local src="$1" dest="$2" mode="${3:-644}"
  [[ -r "$src" ]] || { err "源文件缺失: $src"; return 1; }
  mkdir -p "$(dirname "$dest")"
  cp -f "$src" "$dest" || { err "写入失败: $dest"; return 1; }
  chmod "$mode" "$dest" || { err "chmod 失败: $dest"; return 1; }
  log "已部署 $dest"
}

# 需要跳过的文件列表（由 claude-dev-config 管理或纯本地文件）
# 14-ai.zsh: claude-dev-config 已管理；98-local.zsh: 机器专属，用 template 处理
SYNC_FILES=(
  "00-path-config.zsh"
  "01-core.zsh"
  "02-plugins.zsh"
  "03-appearance.zsh"
  "04-aliases.zsh"
  "05-utils.zsh"
  "06-cluster-tools.zsh"
  "07-data-processing.zsh"
  "08-backup-system.zsh"
  "10-eza.zsh"
  "11-version-bump.zsh"
  "12-rbump.zsh"
  "13-rdev.zsh"
  "99-init.zsh"
)
