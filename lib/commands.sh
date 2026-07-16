# lib/commands.sh — 子命令实现（由 setup.sh source）

usage() {
  cat <<'EOF'
zsh-dev-config — 跨设备 zsh 函数一致性 bootstrap

用法:
  setup.sh apply           部署函数到当前机 ~/zsh/functions（幂等、纯用户态）
  setup.sh export          （作者机）从 live 配置快照进仓库
  setup.sh check           对比已部署 vs 仓库，报漂移（只读）
  setup.sh push <host>     rsync 仓库到 host + ssh 跑 apply（离线投递）
  setup.sh help            显示本帮助

环境变量覆盖（测试/高级用）:
  REPO_ROOT, FUNCS_DIR
EOF
}

# =============================================================================
#  export — 从 ~/zsh/functions/ 快照到仓库
# =============================================================================
cmd_export() {
  local src_dir="${EXPORT_FUNCS_DIR:-$HOME/zsh/functions}"

  log "==> export 从 $src_dir 快照进 $REPO_ROOT/shell/"
  [[ -d "$src_dir" ]] || { err "源目录不存在: $src_dir"; return 1; }

  mkdir -p "$REPO_ROOT/shell"

  local count=0
  for f in "${SYNC_FILES[@]}"; do
    local src="$src_dir/$f"
    if [[ -r "$src" ]]; then
      cp -f "$src" "$REPO_ROOT/shell/$f"
      log "已快照 shell/$f"
      ((count++))
    else
      warn "源文件缺失，跳过: $src"
    fi
  done

  # .zshrc 原样快照
  local zshrc_src="${EXPORT_ZSHRC:-$HOME/.zshrc}"
  if [[ -r "$zshrc_src" ]]; then
    cp -f "$zshrc_src" "$REPO_ROOT/zshrc"
    log "已快照 zshrc"
  else
    warn "~/.zshrc 不存在，跳过"
  fi

  # 98-local.zsh：生成脱敏模板
  local local_src="$src_dir/98-local.zsh"
  if [[ -r "$local_src" ]]; then
    # 替换含 token/密钥/内网 IP 的行，保留结构便于手动填写
    sed -E \
      -e 's/^(export CLUSTER_HOME=).*/\1"<填入超算家目录路径>"/' \
      -e 's/^(export ANTHROPIC_AUTH_TOKEN_[A-Z_]+=).*/\1"<填入 token>"/' \
      -e 's/(ssh[[:space:]]+-X[[:space:]]+)[^[:space:]]+/\\1<host>/g' \
      "$local_src" > "$REPO_ROOT/shell/98-local.zsh.template"
    log "已生成 shell/98-local.zsh.template（已脱敏）"
  else
    warn "98-local.zsh 不存在，跳过模板生成"
  fi

  log "✓ export 完成（$count 个函数文件 + zshrc）"
  warn "请核对 shell/98-local.zsh.template 不含真实 token/密码/内网地址，再提交"
  return 0
}

# =============================================================================
#  apply — 部署到当前机器 ~/zsh/functions/
# =============================================================================
cmd_apply() {
  local dest_dir="${FUNCS_DIR:-$HOME/zsh/functions}"

  log "==> apply 到 $dest_dir"
  mkdir -p "$dest_dir"

  local installed=0 skipped=0
  for f in "${SYNC_FILES[@]}"; do
    local src="$REPO_ROOT/shell/$f"
    [[ -r "$src" ]] || { warn "仓库缺少 $f，跳过"; continue; }
    install_file "$src" "$dest_dir/$f" 644
    case $? in
      0) ((installed++)) ;;
      2) ((skipped++)) ;;
    esac
  done

  # .zshrc：部署到 ~/.zshrc（不在 functions 目录）
  if [[ -r "$REPO_ROOT/zshrc" ]]; then
    install_file "$REPO_ROOT/zshrc" "${ZSHRC:-$HOME/.zshrc}" 644
    case $? in
      0) ((installed++)) ;;
      2) ((skipped++)) ;;
    esac
  fi

  # 98-local.zsh：存在则跳过（保护本地配置），缺失则从模板安装
  if [[ -e "$dest_dir/98-local.zsh" ]]; then
    log "98-local.zsh 已存在，跳过（不覆盖本地配置）"
  elif [[ -r "$REPO_ROOT/shell/98-local.zsh.template" ]]; then
    install_file_force "$REPO_ROOT/shell/98-local.zsh.template" "$dest_dir/98-local.zsh" 600 || return 1
    warn "已从模板安装 98-local.zsh（权限 600）；请手动填入本地路径和 token"
    ((installed++))
  else
    warn "模板 98-local.zsh.template 缺失，跳过"
  fi

  log "✓ apply 完成（安装 $installed，跳过 $skipped）"
  [[ $skipped -gt 0 ]] && warn "有 $skipped 个文件因本地修改被跳过，请手动处理（见上方警告）"
  return 0
}

# =============================================================================
#  check — 漂移检测（只读）
# =============================================================================
cmd_check() {
  local dest_dir="${FUNCS_DIR:-$HOME/zsh/functions}"
  local drift=0

  _cmp() { # <repo_file> <dest_file>
    local r="$1" d="$2"
    if [[ ! -e "$d" ]]; then
      printf 'MISSING  %s\n' "$d"; drift=1
    elif ! diff -q "$r" "$d" >/dev/null 2>&1; then
      printf 'DRIFT    %s\n' "$d"; drift=1
    else
      printf 'OK       %s\n' "$d"
    fi
  }

  for f in "${SYNC_FILES[@]}"; do
    _cmp "$REPO_ROOT/shell/$f" "$dest_dir/$f"
  done

  # .zshrc
  _cmp "$REPO_ROOT/zshrc" "${ZSHRC:-$HOME/.zshrc}"

  # 98-local.zsh：仅存在性检查
  if [[ -e "$dest_dir/98-local.zsh" ]]; then
    printf 'OK       98-local.zsh（存在，内容不比对）\n'
  else
    printf 'MISSING  %s/98-local.zsh\n' "$dest_dir"; drift=1
  fi

  [[ "$drift" == 0 ]] && log "✓ check：无漂移" || warn "check：发现漂移/缺失"
  return "$drift"
}

# =============================================================================
#  push — rsync 仓库到远程 + ssh apply
# =============================================================================
cmd_push() {
  local host="${1:-}"
  [[ -n "$host" ]] || { err "用法: setup.sh push <host>"; return 1; }

  local remote_dir="${PUSH_REMOTE_DIR:-~/zsh-dev-config}"
  local rsync_cmd="${PUSH_RSYNC_CMD:-rsync -avz --delete}"
  local excludes="${PUSH_EXCLUDES:---exclude=.git/}"
  local ssh_cmd="${PUSH_SSH_CMD:-ssh}"

  log "==> push 仓库到 $host:$remote_dir"
  $rsync_cmd $excludes "$REPO_ROOT"/ "$host:$remote_dir/" || { err "rsync 失败"; return 1; }

  log "==> 远程 apply"
  $ssh_cmd "$host" "cd $remote_dir && bash setup.sh apply" || { err "远程 apply 失败"; return 1; }

  log "✓ push 到 $host 完成"
  return 0
}
