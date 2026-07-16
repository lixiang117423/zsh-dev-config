#!/usr/bin/env zsh
# =============================================================================
#  ~/.zshrc - Zsh Configuration
#  重构优化版本 - 简洁清晰的模块化配置
# =============================================================================

# -----------------------------------------------------------------------------
#  [1] 性能优化：快速检查和早期退出
# -----------------------------------------------------------------------------

# 非交互式shell快速退出
[[ $- != *i* ]] && return

# 检查zsh版本兼容性
autoload -U is-at-least
is-at-least 5.1 || {
    echo "警告: 需要 Zsh 5.1 或更高版本" >&2
    return 1
}

# -----------------------------------------------------------------------------
#  [2] 环境变量设置
# -----------------------------------------------------------------------------

# 编辑器
export EDITOR='vim'
export VISUAL='vim'

# 语言环境
export LANG='zh_CN.UTF-8'
export LC_ALL='zh_CN.UTF-8'

# PATH
export PATH="$HOME/.local/bin:$PATH"

# XDG规范目录
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

# -----------------------------------------------------------------------------
#  [3] Zsh 核心选项配置
# -----------------------------------------------------------------------------

# === 3.1 历史记录 ===
# 沿用 ~/.zsh_history（保持与既有历史数据连续）；容量 10 万条
export HISTSIZE=100000
export SAVEHIST=100000
export HISTFILE="${HOME}/.zsh_history"

setopt EXTENDED_HISTORY        # 记录时间戳
setopt SHARE_HISTORY           # 实时跨终端共享（已含追加语义，无需 INC_APPEND）
setopt HIST_EXPIRE_DUPS_FIRST  # 空间不足时优先淘汰重复
setopt HIST_IGNORE_ALL_DUPS    # 删除所有重复条目（比仅连续更彻底）
setopt HIST_IGNORE_SPACE       # 空格开头的命令不入历史（敏感命令）
setopt HIST_REDUCE_BLANKS      # 压缩命令中的多余空格
setopt HIST_VERIFY             # 历史展开前先确认

# === 3.2 目录导航 ===
setopt AUTO_CD               # 输入目录名自动cd
setopt AUTO_PUSHD            # 自动推送到目录栈
setopt PUSHD_IGNORE_DUPS     # 忽略重复目录
setopt PUSHD_SILENT          # 静默pushd

# === 3.3 全局匹配 ===
setopt EXTENDED_GLOB         # 扩展glob模式
setopt GLOB_DOTS             # 匹配隐藏文件
setopt NULL_GLOB             # 无匹配时返回空

# === 3.4 其他选项 ===
setopt INTERACTIVE_COMMENTS  # 允许交互式注释
setopt NO_BEEP              # 禁用提示音
setopt CORRECT              # 命令自动纠错
setopt COMPLETE_IN_WORD     # 单词中补全
setopt ALWAYS_TO_END        # 补全时光标移到末尾

# -----------------------------------------------------------------------------
#  [4] 自动补全系统
# -----------------------------------------------------------------------------

# 创建补全缓存目录
ZSH_CACHE_DIR="${XDG_CACHE_HOME}/zsh"
[[ -d "$ZSH_CACHE_DIR" ]] || mkdir -p "$ZSH_CACHE_DIR"

# 智能初始化补全系统
autoload -Uz compinit
typeset -i updated_at=$(date +'%j' -r ~/.zcompdump 2>/dev/null || stat -f '%Sm' -t '%j' ~/.zcompdump 2>/dev/null || echo 0)
if [ $updated_at != $(date +'%j') ]; then
    compinit -d "$ZSH_CACHE_DIR/zcompdump"
else
    compinit -C -d "$ZSH_CACHE_DIR/zcompdump"
fi

# 补全样式配置
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path "$ZSH_CACHE_DIR/completions"
zstyle ':completion:*' rehash true
zstyle ':completion:*' complete-options true
zstyle ':completion:*' format ' %F{yellow}-- %d --%f'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' verbose yes

# 进程补全优化
zstyle ':completion:*:*:*:*:processes' force-list always
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#) ([0-9a-z-]#)*=01;34=0=01'

# -----------------------------------------------------------------------------
#  [5] 键绑定
# -----------------------------------------------------------------------------

# Emacs模式键绑定
bindkey -e

# 智能历史搜索（如果插件可用）
autoload -U history-search-end
zle -N history-beginning-search-backward-end history-search-end
zle -N history-beginning-search-forward-end history-search-end
bindkey "^P" history-beginning-search-backward-end
bindkey "^N" history-beginning-search-forward-end

# 常用快捷键
bindkey "^A" beginning-of-line
bindkey "^E" end-of-line
bindkey "^K" kill-line
bindkey "^U" kill-whole-line
bindkey "^W" backward-kill-word
bindkey "^R" history-incremental-search-backward

# -----------------------------------------------------------------------------
#  [6] 插件系统
# -----------------------------------------------------------------------------

# 插件基础路径
# readonly ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
# readonly PLUGIN_DIR="$ZSH_CUSTOM/plugins"
# 插件基础路径
if [[ -z "$ZSH_CUSTOM" ]]; then
  readonly ZSH_CUSTOM="$HOME/.oh-my-zsh/custom"
fi

if [[ -z "$PLUGIN_DIR" ]]; then
  readonly PLUGIN_DIR="$ZSH_CUSTOM/plugins"
fi

# 插件加载函数
load_plugin() {
    local plugin_name="$1"
    local plugin_path="$PLUGIN_DIR/$plugin_name"
    local plugin_file="$plugin_path/$plugin_name.zsh"
    
    if [[ -f "$plugin_file" ]]; then
        source "$plugin_file"
        return 0
    else
        echo "插件 $plugin_name 未找到: $plugin_file" >&2
        return 1
    fi
}

# 核心插件加载
if [[ -d "$PLUGIN_DIR" ]]; then
    # 自动建议插件
    if load_plugin "zsh-autosuggestions"; then
        ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#666666,underline"
        ZSH_AUTOSUGGEST_STRATEGY=(history completion)
        ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
    fi
    
    # 历史子串搜索
    if load_plugin "zsh-history-substring-search"; then
        bindkey '^[[A' history-substring-search-up
        bindkey '^[[B' history-substring-search-down
        HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND='bg=yellow,fg=black,bold'
        HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND='bg=red,fg=white,bold'
    fi
    
    # 语法高亮（必须最后加载）
    load_plugin "zsh-syntax-highlighting"
fi

# -----------------------------------------------------------------------------
#  [7] 外部工具初始化
# -----------------------------------------------------------------------------

# === 7.1 Conda/Mamba 初始化 ===

# === 7.2 Starship 提示符 ===
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init zsh)"
else
    # 简洁的备用提示符
    autoload -U colors && colors
    PS1='%{$fg[cyan]%}%n@%m%{$reset_color%}:%{$fg[yellow]%}%~%{$reset_color%}%# '
fi

# === 7.3 其他工具集成 ===
# Tabby Terminal 集成
if [[ "$TERM_PROGRAM" == "Tabby" ]]; then
    precmd() {
        echo -n "\x1b]1337;CurrentDir=$(pwd)\x07"
    }
fi

# -----------------------------------------------------------------------------
#  [8] 函数定义区域
# -----------------------------------------------------------------------------

# === 8.1 配置管理函数 ===
reload() {
    echo "🔄 重新加载zsh配置..."
    source ~/.zshrc
    echo "✅ 配置重新加载完成"
    command -v welcome >/dev/null 2>&1 && welcome
}

# === 8.2 函数帮助系统 ===
fun() {
    local usage="用法: fun [选项] [类别]
选项:
  -s, --search TERM    搜索包含指定词汇的函数
  -h, --help          显示此帮助信息

类别:
  file     文件操作函数
  data     数据处理函数  
  system   系统工具函数
  backup   备份管理函数
  bio      生物信息学函数
  dev      开发工具函数
  net      网络工具函数"

    # 参数解析
    local search_mode=false
    local search_term=""
    local category=""
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                echo "$usage"
                return 0
                ;;
            -s|--search)
                if [[ -z "$2" ]]; then
                    echo "错误: --search 需要提供搜索词" >&2
                    return 1
                fi
                search_mode=true
                search_term="$2"
                shift 2
                ;;
            file|data|system|backup|bio|dev|net)
                category="$1"
                shift
                ;;
            *)
                echo "错误: 未知参数 '$1'" >&2
                echo "$usage"
                return 1
                ;;
        esac
    done
    
    # 函数列表（分离到外部文件会更好）
    local functions=(
        "file:x:智能解压缩:x archive.tar.gz"
        "file:uz:解压到指定目录:uz archive.zip /target/dir"  
        "file:mkcd:创建并进入目录:mkcd new_project"
        "data:csv_head:显示CSV头部:csv_head data.csv 10"
        "data:csv_stats:CSV统计信息:csv_stats data.csv"
        "system:sysinfo:系统信息:sysinfo"
        "system:myip:显示IP地址:myip"
        "backup:backup_home:备份用户目录:backup_home"
        "bio:index_genome:构建基因组索引:index_genome genome.fa"
        "dev:serve:本地HTTP服务:serve 8080"
        "net:port:端口检查:port 22"
    )
    
    _display_functions() {
        local cat="$1"
        local cat_display="$2"
        local found=false
        
        for func_info in "${functions[@]}"; do
            local func_cat="${func_info%%:*}"
            if [[ "$func_cat" == "$cat" ]]; then
                if [[ "$found" == false ]]; then
                    echo -e "\n$cat_display"
                    echo "$(printf '%.0s─' {1..40})"
                    found=true
                fi
                
                local remaining="${func_info#*:}"
                local func_name="${remaining%%:*}"
                remaining="${remaining#*:}"
                local func_desc="${remaining%%:*}"
                local func_usage="${remaining#*:}"
                
                printf "  %-15s %s\n" "$func_name" "$func_desc"
                printf "  %-15s 示例: %s\n" "" "$func_usage"
            fi
        done
    }
    
    # 搜索模式
    if [[ "$search_mode" == true ]]; then
        echo "🔍 搜索结果: '$search_term'"
        local found_count=0
        for func_info in "${functions[@]}"; do
            if [[ "$func_info" == *"$search_term"* ]]; then
                ((found_count++))
                local remaining="${func_info#*:}"
                local func_name="${remaining%%:*}"
                remaining="${remaining#*:}"
                local func_desc="${remaining%%:*}"
                local func_usage="${remaining#*:}"
                
                printf "  %-15s %s\n" "$func_name" "$func_desc"
                printf "  %-15s 示例: %s\n" "" "$func_usage"
            fi
        done
        [[ $found_count -eq 0 ]] && echo "  未找到匹配的函数"
        return 0
    fi
    
    # 显示函数列表
    echo "📚 自定义函数列表"
    
    if [[ -n "$category" ]]; then
        case "$category" in
            file) _display_functions "file" "📁 文件操作" ;;
            data) _display_functions "data" "📊 数据处理" ;;
            system) _display_functions "system" "🔧 系统工具" ;;
            backup) _display_functions "backup" "💾 备份管理" ;;
            bio) _display_functions "bio" "🧬 生物信息学" ;;
            dev) _display_functions "dev" "💻 开发工具" ;;
            net) _display_functions "net" "🌐 网络工具" ;;
        esac
    else
        _display_functions "file" "📁 文件操作"
        _display_functions "data" "📊 数据处理"
        _display_functions "system" "🔧 系统工具"
        _display_functions "backup" "💾 备份管理"
        _display_functions "bio" "🧬 生物信息学"
        _display_functions "dev" "💻 开发工具"
        _display_functions "net" "🌐 网络工具"
        
        echo -e "\n💡 使用提示:"
        echo "  fun file                    显示文件操作函数"
        echo "  fun -s extract             搜索相关函数"
        echo "  <函数名> -h                查看函数帮助"
    fi
}

# 别名设置
alias funcs=fun
alias functions=fun
alias f=fun

# -----------------------------------------------------------------------------
#  [9] 外部函数加载
# -----------------------------------------------------------------------------

# 从外部目录加载函数
load_external_functions() {
    local func_dir="$HOME/zsh/functions"
    
    if [[ -d "$func_dir" ]]; then
        for func_file in "$func_dir"/*.zsh; do
            [[ -r "$func_file" ]] && source "$func_file"
        done
    else
        echo "提示: 可创建 $func_dir 目录存放自定义函数" >&2
    fi
}

load_external_functions

# -----------------------------------------------------------------------------
#  [10] 自动补全扩展
# -----------------------------------------------------------------------------

# 文件类型相关补全
if [[ -n "$ZSH_VERSION" ]]; then
    local archive_pattern="*.(tar.gz|tgz|tar.bz2|tbz2|tar.xz|txz|tar.Z|tar|zip|rar|7z|gz|bz2|xz|Z|deb|rpm)"
    
    # 为解压函数添加文件类型补全
    for cmd in x uz extract; do
        compdef "_files -g \"$archive_pattern\"" "$cmd"
    done
    
    # fun函数补全
    _fun_completion() {
        _arguments \
            '(-s --search)'{-s,--search}'[搜索函数]:search term:' \
            '(-h --help)'{-h,--help}'[显示帮助]' \
            '1:category:(file data system backup bio dev net)'
    }
    compdef _fun_completion fun funcs functions f
fi

# -----------------------------------------------------------------------------
#  [11] 本地配置加载
# -----------------------------------------------------------------------------

# 加载本地自定义配置
for local_config in "$HOME/.zshrc.local" "$HOME/.config/zsh/local.zsh"; do
    [[ -r "$local_config" ]] && source "$local_config"
done

# -----------------------------------------------------------------------------
#  [12] 清理和欢迎信息
# -----------------------------------------------------------------------------

# 清理临时变量
unset ZSH_CACHE_DIR updated_at

# 清理函数
unfunction load_plugin load_external_functions 2>/dev/null

# # 交互式shell欢迎信息
# if [[ -o interactive && -o login ]]; then
#     echo "🎯 Zsh 配置加载完成 | 输入 'fun' 查看自定义函数"
# fi

# =============================================================================
#  配置文件结束
# =============================================================================

FUNCNEST=100

test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"

# OpenClaw Completion（存在才加载）
[[ -r "${HOME}/.openclaw/completions/openclaw.zsh" ]] && source "${HOME}/.openclaw/completions/openclaw.zsh"


# nanobrew
export PATH="/opt/nanobrew/prefix/bin:$PATH"

# >>> alipay-bot-cli >>>
export PATH="$HOME/.local/bin:$PATH"
# <<< alipay-bot-cli <<<

# >>> ghostty-terminal-config >>>
# 以下内容由 ghostty-terminal-config 安装脚本自动追加
# 删除方法: 移除从 >>> 到 <<< 之间的所有内容
# 历史记录配置已统一到上方 [3.1]，此处不再重复（原先会覆盖 HISTSIZE/HISTFILE）

# ==============================================================================
# zsh-completions | 补全增强
# ==============================================================================
# 扩展 zsh 的 Tab 补全候选列表，支持更多命令的参数补全
# 使用方法: 输入命令后按 Tab 键
# 注意: fpath 必须在 compinit 之前，否则补全定义不会被扫描到
fpath=(/opt/homebrew/share/zsh-completions $fpath)
autoload -Uz compinit && compinit -u
# Tab 补全时显示候选菜单，连续按 Tab 可用光标在列表中移动选择
zstyle ':completion:*' menu select
# 补全大小写不敏感，输入 cd dow 可以补出 Downloads
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

# Starship 已在上方 [7.2] 初始化（含无 starship 时的备用提示符），此处不重复

# ==============================================================================
# fzf | 模糊搜索
# ==============================================================================
# 交互式模糊搜索工具，为 zsh 注册快捷键和补全
# 使用方法:
#   Ctrl+R  模糊搜索历史命令
#   Ctrl+T  模糊搜索当前目录下的文件
#   命令 **<Tab>  触发 fzf 补全，如: cd **<Tab>、kill **<Tab>
source <(fzf --zsh)

# ==============================================================================
# zoxide | 智能目录跳转
# ==============================================================================
# 记录你访问过的目录，根据频率和时间智能匹配
# 使用方法:
#   z foo        跳转到路径包含 "foo" 的最常访问目录
#   z foo bar    匹配同时包含 "foo" 和 "bar" 的路径
#   zi foo       交互模式（配合 fzf 选择）
# 数据文件: ~/.local/share/zoxide/db.zo（自动衰减，无需清理）
# 注意: 不要设置 alias cd="z"，会导致 zoxide 无法正确记录访问
eval "$(zoxide init zsh)"

# ==============================================================================
# Yazi | 终端文件管理器
# ==============================================================================
# 使用方法:
#   yazi       打开文件管理器，退出后留在原目录
#   y          打开文件管理器，退出后自动 cd 到浏览的目录
# 常用键: j/k 上下移动, l 进入, h 返回, q 退出, 空格 选中, d 删除, r 重命名
# 注意: 函数中用 command cat 和 builtin cd 是为了避免被下面的 alias 干扰
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

# ==============================================================================
# zsh-autosuggestions | 自动建议
# ==============================================================================
# 根据历史命令在光标后显示灰色建议
# 使用方法: 输入时自动出现灰色提示，按 → 或 Ctrl+F 接受
# 注意: 依赖历史记录，上面的 HISTFILE 配置不能少
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# ==============================================================================
# zsh-syntax-highlighting | 语法高亮
# ==============================================================================
# 命令输入时实时着色：存在的命令绿色，不存在的红色，字符串高亮等
# 注意: 官方要求必须是最后一个被 source 的插件，否则无法正确高亮其他插件的命令
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ==============================================================================
# 快捷键
# ==============================================================================
# Ctrl+F 接受 autosuggestions 的建议（默认是 → 键，Ctrl+F 更顺手）
bindkey '^F' autosuggest-accept

# ==============================================================================
# 别名
# ==============================================================================
# eza | 替代 ls，支持彩色输出、文件图标、目录优先
# 使用方法: ls 普通列表, ll 详细列表, lt 树形视图
alias ls="eza --icons --group-directories-first"
alias ll="eza -l --icons --sort=name"
alias lt="eza --tree --icons --level=2"

# bat | 替代 cat，支持语法高亮
# 使用方法: cat 文件名（实际调用 bat）
# 注意: --paging=never 禁用分页，--style=plain 去掉行号等装饰，只保留语法高亮
alias cat="bat --paging=never --style=plain"
# <<< ghostty-terminal-config <<<

# autojump
[[ -s /opt/homebrew/opt/autojump/etc/profile.d/autojump.sh ]] && . /opt/homebrew/opt/autojump/etc/profile.d/autojump.sh
