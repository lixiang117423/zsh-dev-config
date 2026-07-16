# =============================================================================
#  04-aliases.zsh - 别名定义模块
#  Aliases Definition Module
# =============================================================================

# -----------------------------------------------------------------------------
#  系统与导航别名 (System & Navigation Aliases)
# -----------------------------------------------------------------------------
if [[ "$(uname)" == "Darwin" ]]; then
  # macOS: 使用 -G 参数启用颜色
  alias ls='ls -G'
  alias l='ls -CFG'
  alias ll='ls -lFGh'
  alias la='ls -AG'
  alias lh='ls -lhG'
else
  # Linux: 使用 --color=auto
  alias ls='ls --color=auto'
  alias l='ls -CF --color=auto'
  alias ll='ls -lFh --color=auto'
  alias la='ls -A --color=auto'
  alias lh='ls -lh --color=auto'
fi
alias lk='ls -lhtr'          # 按修改时间逆序排序
alias lw='ll | wc -l'         # 计算文件和目录总数
alias cn='cd ~/NutstoreFiles/'
alias less='less -S'
alias md='mkdir -p'           # 创建目录（包括父目录）
alias vim="nvim"
alias e="micro"
alias ee="exit"

alias ..='cd ..'
alias ...='cd .. && cd ..'
alias ....='cd ../../..'
alias .....='cd ../../../..'
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
alias hh="head"
alias tt='tail'
alias np='nohup'
alias pp='python'
alias cp='cp -r'
alias rr='rm'
alias xx='/opt/homebrew/bin/bat --paging=never'
alias tohexo='cd ~/NutstoreFiles/03.编程相关/hexo'
alias off="ssh -X offline"
alias on="ssh -X online"


# -----------------------------------------------------------------------------
#  系统工具别名 (System Tools Aliases)
# -----------------------------------------------------------------------------
# btop: 使用系统命令
unalias top 2>/dev/null  # 先取消可能存在的别名
top() {
    if command -v btop >/dev/null 2>&1; then
        command btop "$@"
    else
        echo "错误: 找不到 btop 命令"
        return 1
    fi
}

# -----------------------------------------------------------------------------
#  安全删除配置 (Safe Delete Configuration)
# -----------------------------------------------------------------------------
# trash-put: 使用系统命令
unalias trash-put 2>/dev/null  # 先取消可能存在的别名
trash-put() {
    if command -v trash-put >/dev/null 2>&1; then
        command trash-put "$@"
    else
        echo "错误: 找不到 trash-put 命令"
        return 1
    fi
}
alias truerm='command rm'     # 原始rm命令

# 危险操作：强制递归删除（需要确认）
unalias rf 2>/dev/null  # 先取消可能存在的别名
rf() {
  echo "⚠️  警告: 即将执行 'rm -rf' 强制删除操作！"
  echo "要删除的文件/目录:"
  for item in "$@"; do
    echo "  - $item"
  done
  printf "确认继续? (yes/NO): "
  read -r response
  if [[ "$response" == "yes" ]]; then
    command rm -rf "$@"
  else
    echo "操作已取消"
  fi
}

# -----------------------------------------------------------------------------
#  Git 版本控制别名 (Git Version Control Aliases)
# -----------------------------------------------------------------------------
alias gs='git status'
alias ga='git add'
alias gc='git commit'
alias gp='git push'
alias gl='git log --oneline --graph'

# -----------------------------------------------------------------------------
#  集群管理别名 (Cluster Management Aliases) - 仅 Linux
# -----------------------------------------------------------------------------
if [[ "$(uname)" != "Darwin" ]]; then
  alias cs="csub"
  alias cv="cview"
  # alias cj="cjobs"
  alias cj='cj_formatted'
  alias cc='scancel -n'
fi

# -----------------------------------------------------------------------------
#  Conda/Mamba 包管理别名 (Conda/Mamba Package Management Aliases)
# -----------------------------------------------------------------------------
alias mm='mamba'
alias mmi="mamba install --freeze-installed"
alias mmb="mamba install --freeze-installed -c bioconda"
alias mml='mamba env list'
alias mma='mamba activate'
alias mmd='conda deactivate'
alias mmt='mamba activate bioinftools'

# -----------------------------------------------------------------------------
#  下载与网络工具别名 (Download & Network Tools Aliases)
# -----------------------------------------------------------------------------
alias get='axel -n 30'
alias d='axel -n 30'
alias getaws="aws s3 cp --no-sign-request"
alias lnd="${HOME}/software/macnd/macnd"
# -----------------------------------------------------------------------------
#  生物信息学工具别名 (Bioinformatics Tools Aliases)
# -----------------------------------------------------------------------------
alias gg="gunzip *.gz"
alias ss="sed -i -e 's/ //g' -e 's/dna:.\{1,1000\}//g' *.fa"
alias bb="biopytools"

# -----------------------------------------------------------------------------
#  复杂别名（通过函数实现） (Complex Aliases via Functions)
# -----------------------------------------------------------------------------
alias pg='_pg(){ ps aux | grep "$1" };_pg'
alias git2hub='_f() { git add . && git commit -m "$1" && git push origin; }; _f'
alias gh='_gh(){ grep ">" "$1" | head; };_gh'
alias ww='_ww(){ wget "$1" -O "$2"; };_ww'
alias dl='wget -c'

# -----------------------------------------------------------------------------
#  备份系统别名 (Backup System Aliases)
# -----------------------------------------------------------------------------
alias backup-envs='backup_envs'
alias backup-conda='backup_envs'
alias smart-backup='smart_backup_envs'
alias check-changes='check_env_changes'
alias backup-status='backup_status'
alias setup-backup='setup_weekly_backup'
alias backup-history='backup_history'
alias analyze-history='analyze_history'
alias search-history='search_history'
alias debug-envs='debug_conda_envs'
alias test-backup='test_backup_envs'
alias health-check='health_check'
alias cs='copybiopytools'
# -----------------------------------------------------------------------------
#  压缩解压别名 (Archive Extraction Aliases)
# -----------------------------------------------------------------------------
# x 是主解压命令（在 05-utils.zsh 中定义）
# 以下是常用的替代名称别名
alias uz='x'           # 中文：解压（解压缩）
alias extract='x'      # 英文：extract（提取）
alias unpack='x'       # 英文：unpack（解包）
alias xk='x --keep'    # keep: 保留原压缩文件
alias xr='x --remove'  # remove: 解压后删除原文件


# 模块加载成功标记
export ZSH_MODULE_ALIASES_LOADED=1
