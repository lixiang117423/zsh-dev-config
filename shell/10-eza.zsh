# =============================================================================
#  10.eza.zsh - EZA (现代化 ls 替代工具) 配置模块
#  EZA Configuration Module
# =============================================================================

# -----------------------------------------------------------------------------
#  EZA 命令检测 (EZA Command Detection)
# -----------------------------------------------------------------------------
if [[ -x "$HOME/.local/bin/eza" ]]; then
    EZA_CMD="$HOME/.local/bin/eza"
elif command -v eza &> /dev/null; then
    EZA_CMD="eza"
elif command -v exa &> /dev/null; then
    EZA_CMD="exa"
else
    EZA_CMD="ls"
fi

# -----------------------------------------------------------------------------
#  颜色和样式设置 (Colors and Style)
# -----------------------------------------------------------------------------
export EZA_COLORS="ur=0:uw=0:ux=0:ue=0:gr=0:gw=0:gx=0:tr=0:tw=0:tx=0:su=0:sf=0:xa=0:sn=38;5;244:sb=38;5;244:da=38;5;61:gm=38;5;203:gd=38;5;203:gv=38;5;203:gt=38;5;203"
export EZA_TIME_STYLE="long-iso"

# -----------------------------------------------------------------------------
#  基础别名 (Basic Aliases)
# -----------------------------------------------------------------------------
# 使用函数而不是别名，以获得更好的补全支持
# 需要先取消可能存在的别名
unalias ls ll la l lf 2>/dev/null

alias ls="$EZA_CMD --icons --group-directories-first"

# 核心列表别名 - 使用别名而不是函数，以获得更好的补全支持
alias ll="$EZA_CMD -l --icons --time-style=long-iso"
alias la="$EZA_CMD -la --icons --group-directories-first --time-style=long-iso"
alias l="$EZA_CMD -la --icons --group-directories-first --git --time-style=long-iso --total-size"
alias lf="$EZA_CMD -la --icons --group-directories-first --git --time-style=long-iso"

# 其他实用别名
alias lw='ll | wc -l'         # 计算文件和目录总数（使用 ll 即 eza）

# -----------------------------------------------------------------------------
#  简短别名 (Short Aliases)
# -----------------------------------------------------------------------------
alias esa="$EZA_CMD --icons --group-directories-first"
alias esal="$EZA_CMD -la --icons --group-directories-first --git --time-style=long-iso"
alias esat="$EZA_CMD --tree --icons --git-ignore"

# -----------------------------------------------------------------------------
#  帮助别名 (Help Aliases)
# -----------------------------------------------------------------------------
alias esa-help="eza_help"
alias esa-h="eza_help"
alias esa-man="eza_man"
alias esa-options="eza_options"
alias esa-examples="eza_examples"

# -----------------------------------------------------------------------------
#  功能函数别名 (Function Aliases)
# -----------------------------------------------------------------------------
alias esa-recent="lrecent"
alias esa-big="lbig"
alias esa-stat="lstat"
alias esa-git="lgit"
alias esa-proj="lproj"
alias esa-tree="ltree"
alias esa-dark="eza_dark"
alias esa-light="eza_light"

# -----------------------------------------------------------------------------
#  扩展别名 (Extended Aliases)
# -----------------------------------------------------------------------------
# 树状显示
alias lt="$EZA_CMD --tree --icons --git-ignore"
alias lt2="$EZA_CMD --tree --level=2 --icons --git-ignore"
alias lt3="$EZA_CMD --tree --level=3 --icons --git-ignore"

# Git 相关
alias lg="$EZA_CMD -la --git --icons --group-directories-first"
alias lgs="$EZA_CMD -la --git --git-repos --icons --group-directories-first"

# 排序相关
alias lm="$EZA_CMD -la --sort=modified --icons --time-style=long-iso"
alias ls_size="$EZA_CMD -la --sort=size --icons"
alias lnn="$EZA_CMD -la --sort=name --icons"
alias le="$EZA_CMD -la --sort=extension --icons"

# 特殊显示
alias ld="$EZA_CMD -D --icons"
alias lh="$EZA_CMD -la --header --icons"

# -----------------------------------------------------------------------------
#  实用函数 (Utility Functions)
# -----------------------------------------------------------------------------

# 智能树状显示
function ltree() {
    local level=${1:-2}
    local path=${2:-.}
    $EZA_CMD --tree --level=$level --icons --git-ignore "$path"
}

# 详细的项目浏览
function lproj() {
    local path=${1:-.}
    echo "📁 项目概览: $path"
    echo "===================="
    $EZA_CMD -la --git --icons --group-directories-first --time-style=long-iso "$path"
    echo ""
    echo "🌲 目录结构:"
    echo "===================="
    $EZA_CMD --tree --level=2 --icons --git-ignore "$path"
}

# 查找最近修改的文件
function lrecent() {
    local count=${1:-10}
    local path=${2:-.}
    echo "🕒 最近修改的 $count 个文件:"
    echo "========================="
    $EZA_CMD -la --sort=modified --icons --time-style=long-iso "$path" 2>/dev/null | head -n $((count + 1))
}

# 查找最大的文件
function lbig() {
    local count=${1:-10}
    local path=${2:-.}
    echo "📊 最大的 $count 个文件:"
    echo "===================="
    $EZA_CMD -la --sort=size --reverse --icons "$path" 2>/dev/null | head -n $((count + 1))
}

# 显示文件统计信息
function lstat() {
    local path=${1:-.}
    echo "📈 文件统计: $path"
    echo "=================="

    if [[ ! -d "$path" ]]; then
        echo "❌ 路径不存在: $path"
        return 1
    fi

    local total_files=$($EZA_CMD -a "$path" 2>/dev/null | wc -l | tr -d ' ')
    local dir_count=$($EZA_CMD -D "$path" 2>/dev/null | wc -l | tr -d ' ')

    echo "总文件数: $total_files"
    echo "目录数量: $dir_count"
    echo "普通文件: $((total_files - dir_count))"
    echo ""
    echo "📋 详细信息:"
    echo "============"
    $EZA_CMD -la --icons --group-directories-first "$path"
}

# Git 状态快速查看
function lgit() {
    local path=${1:-.}
    if [[ -d "$path/.git" ]]; then
        echo "🔄 Git 状态: $path"
        echo "================="
        $EZA_CMD -la --git --icons --group-directories-first "$path"
        echo ""
        echo "🌿 Git 分支信息:"
        echo "==============="
        git -C "$path" status --short
    else
        echo "❌ 不是 Git 仓库: $path"
        $EZA_CMD -la --icons --group-directories-first "$path"
    fi
}

# 比较两个目录
function lcompare() {
    if [[ $# -ne 2 ]]; then
        echo "用法: lcompare <目录1> <目录2>"
        return 1
    fi

    echo "📂 目录比较:"
    echo "============"
    echo "目录1: $1"
    $EZA_CMD -la --icons --group-directories-first "$1"
    echo ""
    echo "目录2: $2"
    $EZA_CMD -la --icons --group-directories-first "$2"
}

# -----------------------------------------------------------------------------
#  主题切换 (Theme Switching)
# -----------------------------------------------------------------------------
function eza_dark() {
    export EZA_COLORS="ur=0:uw=0:ux=0:ue=0:gr=0:gw=0:gx=0:tr=0:tw=0:tx=0:su=0:sf=0:xa=0:sn=38;5;244:sb=38;5;244:da=38;5;61:gm=38;5;203:gd=38;5;203:gv=38;5;203:gt=38;5;203"
    echo "🌙 切换到暗色主题"
}

function eza_light() {
    export EZA_COLORS="ur=0:uw=0:ux=0:ue=0:gr=0:gw=0:gx=0:tr=0:tw=0:tx=0:su=0:sf=0:xa=0:sn=38;5;100:sb=38;5;100:da=38;5;33:gm=38;5;196:gd=38;5;196:gv=38;5;196:gt=38;5;196"
    echo "☀️ 切换到亮色主题"
}

# -----------------------------------------------------------------------------
#  帮助函数 (Help Functions)
# -----------------------------------------------------------------------------
function eza_man() {
    if [[ "$EZA_CMD" == *"eza"* ]] || [[ "$EZA_CMD" == *"exa"* ]]; then
        echo "📖 EZA/EXA 原始帮助文档:"
        echo "======================="
        $EZA_CMD --help
    else
        echo "📖 LS 帮助文档:"
        echo "==============="
        ls --help 2>/dev/null || man ls
    fi
}

function eza_options() {
    if [[ "$EZA_CMD" == *"eza"* ]] || [[ "$EZA_CMD" == *"exa"* ]]; then
        echo "🔧 EZA/EXA 常用选项详解:"
        echo "======================="
        echo ""
        echo "📋 基础选项:"
        echo "  -l, --long         使用长格式显示详细信息"
        echo "  -a, --all          显示隐藏文件和以.开头的文件"
        echo "  -h, --header       显示表头"
        echo "  -r, --reverse      反向排序"
        echo "  -s, --sort=WORD    排序方式: name|size|extension|modified|created"
        echo ""
        echo "🎨 显示选项:"
        echo "  --icons            显示文件类型图标"
        echo "  --group-directories-first  目录优先显示"
        echo "  --git              显示Git状态"
        echo ""
        echo "🌳 树状显示:"
        echo "  -T, --tree         以树状结构显示"
        echo "  -L, --level=NUM    限制树的层级深度"
        echo "  --git-ignore       忽略.gitignore中的文件"
        echo ""
        echo "⏰ 时间格式:"
        echo "  --time-style=STYLE 时间显示格式: default|iso|long-iso|relative"
    else
        echo "当前使用的是系统 ls 命令，选项有限"
    fi
}

function eza_examples() {
    echo "🚀 EZA 使用示例:"
    echo "==============="
    echo ""
    echo "⚡ 推荐命令:"
    echo "  esa                    # 基础列表 + 图标"
    echo "  esal                   # 详细列表 + Git状态 + 图标"
    echo "  esat                   # 树状结构 + 图标"
    echo "  esa-recent 5           # 最近5个文件"
    echo "  esa-big 10             # 最大10个文件"
    echo "  esa-tree 3             # 3层树状结构"
    echo ""
    echo "📁 传统用法:"
    echo "  eza                    # 基本列表"
    echo "  eza -l                 # 长格式"
    echo "  eza -la                # 长格式 + 隐藏文件"
    echo ""
    echo "🌳 树状显示:"
    echo "  eza --tree             # 树状结构"
    echo "  eza --tree -L 2        # 限制2层"
    echo ""
    echo "📊 排序:"
    echo "  eza -l --sort=size     # 按大小排序"
    echo "  eza -l --sort=modified # 按修改时间"
    echo ""
    echo "🔄 Git 集成:"
    echo "  eza -la --git          # 显示Git状态"
    echo ""
    echo "🎨 主题切换:"
    echo "  esa-dark               # 切换暗色主题"
    echo "  esa-light              # 切换亮色主题"
}

function eza_help() {
    echo "🚀 EZA 快捷命令帮助"
    echo "=================="
    echo ""
    echo "⚡ 简短别名:"
    echo "  esa               - 基础列表显示"
    echo "  esal              - 详细列表 + Git状态"
    echo "  esat              - 树状显示"
    echo "  esa-help          - 显示此帮助"
    echo "  esa-man           - 原始帮助文档"
    echo "  esa-options       - 详细选项说明"
    echo "  esa-examples      - 使用示例"
    echo ""
    echo "📋 传统别名:"
    echo "  ls, ll, la, l     - 基本列表显示"
    echo "  lt, lt2, lt3      - 树状显示 (1-3层)"
    echo "  lg, lgs           - Git 状态显示"
    echo "  ld, lh            - 目录/带表头显示"
    echo ""
    echo "⚡ 功能函数:"
    echo "  esa-recent [数量] [路径] - 最近修改的文件"
    echo "  esa-big [数量] [路径]    - 最大的文件"
    echo "  esa-stat [路径]         - 文件统计信息"
    echo "  esa-git [路径]          - Git 状态查看"
    echo "  esa-tree [层数] [路径]   - 智能树状显示"
    echo ""
    echo "🎨 主题切换:"
    echo "  esa-dark            - 切换到暗色主题"
    echo "  esa-light           - 切换到亮色主题"
    echo ""
    echo "💡 提示:"
    echo "  - 推荐使用 'esa-' 开头的简短命令"
    echo "  - 大部分函数支持路径参数，默认为当前目录"
    echo ""
    echo "🔗 更多信息:"
    echo "  官方文档: https://github.com/eza-community/eza"
}

# 初始化提示已禁用（如需启用，在此 echo 提示信息）

# -----------------------------------------------------------------------------
#  补全配置 (Completion Configuration)
# -----------------------------------------------------------------------------
if [[ -n "$ZSH_VERSION" ]] && (( ${+functions[compdef]} )); then
    # 基础别名 - ls/la/l/lf 使用 _eza 补全以获得更好的选项支持
    compdef _eza ls la l lf 2>/dev/null

    # ll 使用文件路径补全（不支持选项补全，但支持 Tab 补全路径）
    compdef '_files -/' ll 2>/dev/null

    # 树状显示别名
    compdef _eza lt lt2 lt3 2>/dev/null

    # Git 相关别名
    compdef _eza lg lgs 2>/dev/null

    # 排序相关别名
    compdef _eza lm ls_size lnn le 2>/dev/null

    # 特殊显示别名
    compdef _eza ld lh 2>/dev/null

    # 简短别名
    compdef _eza esa esal esat 2>/dev/null
fi

# -----------------------------------------------------------------------------
#  模块加载成功标记
# -----------------------------------------------------------------------------
export ZSH_MODULE_EZA_LOADED=1
