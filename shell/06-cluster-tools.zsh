# =============================================================================
#  06-cluster-tools.zsh - 集群工具模块
#  Cluster Tools Module
# =============================================================================

# 仅在 Linux 系统上加载此模块（集群管理工具在 macOS 上不可用）
if [[ "$(uname)" == "Darwin" ]]; then
  export ZSH_MODULE_CLUSTER_TOOLS_LOADED=0
  return
fi

# -----------------------------------------------------------------------------
#  集群作业提交函数 (Cluster Job Submission Function)
# -----------------------------------------------------------------------------
function sub() {
  local JOB_NAME="" QUEUE="c01" CPUS=88 MEM=500 HOSTS=1 GPUS=0
  local OUT_FILE="" ERR_FILE="" SCRIPT_TO_RUN=""

  local usage="
Usage: sub [job_name] [OPTIONS] /path/to/your/script.sh
   or: sub [OPTIONS] -j <job_name> /path/to/your/script.sh

  'csub' 命令的封装,简化作业提交。🚀

必填项: 📌
  job_name            作业名称 (位置参数,推荐用法)
  /path/to/script.sh  要运行的脚本路径 (最后一个参数)

选项: ⚙️
  -j <name>       作业名称 (选项参数,向后兼容)
  -q <queue>      队列名称 (默认: ${QUEUE})
  -n <number>     CPU 核心数 (默认: ${CPUS})
  -m <gigabytes>  内存大小 (GB) (默认: ${MEM})
  -g <number>     GPU 数量 (默认: ${GPUS})
  -h <number>     主机/节点数 (默认: ${HOSTS})
  -o <path>       标准输出文件 (默认: 99.log/YYYY-MM-DD-JOB_NAME.out)
  -e <path>       标准错误文件 (默认: 99.log/YYYY-MM-DD-JOB_NAME.err)
  --help          显示此帮助信息 ❓

示例: 💡
  sub my_job script.sh                    # 简单用法, 日志为 99.log/2023-10-27-my_job.out
  sub my_job -q c02 -n 64 script.sh       # 指定队列和CPU数
  sub my_job -g 2 script.sh               # 使用2个GPU
  sub -j my_job script.sh                 # 传统用法(向后兼容)
"

  if [[ $# -eq 0 ]] || [[ "$1" == "--help" ]]; then
    echo "$usage"
    return 0
  fi

  if [[ "$1" != -* ]]; then
    JOB_NAME="$1"
    shift
  fi

  while getopts ":j:q:n:m:h:o:e:g:" opt; do
    case ${opt} in
      j)
        if [[ -n "$JOB_NAME" ]]; then
          echo "⚠️ 警告: 作业名称已通过位置参数设置为 '$JOB_NAME'，忽略 -j 选项" >&2
        else
          JOB_NAME="$OPTARG"
        fi
        ;;
      q) QUEUE="$OPTARG" ;;
      n) CPUS="$OPTARG" ;;
      m) MEM="$OPTARG" ;;
      h) HOSTS="$OPTARG" ;;
      o) OUT_FILE="$OPTARG" ;;
      e) ERR_FILE="$OPTARG" ;;
      g) GPUS="$OPTARG" ;;
      \?) echo "❌ 无效选项: -$OPTARG" >&2; echo "$usage"; return 1 ;;
      :) echo "❌ 选项 -$OPTARG 需要一个参数" >&2; echo "$usage"; return 1 ;;
    esac
  done
  shift $((OPTIND -1))

  SCRIPT_TO_RUN="$1"
  if [[ -z "$JOB_NAME" ]]; then
    echo "❌ 错误: 必须指定作业名称。" >&2
    echo "  方式1: sub <job_name> <script>" >&2
    echo "  方式2: sub -j <job_name> <script>" >&2
    echo "$usage"
    return 1
  fi
  if [[ -z "$SCRIPT_TO_RUN" ]]; then
    echo "❌ 错误: 必须在最后指定要运行的脚本。" >&2
    echo "$usage"
    return 1
  fi

  # 📅 获取当前日期，格式为 YYYY-MM-DD
  local TODAY
  TODAY=$(date +'%Y-%m-%d')

  # 📂 在设置默认文件名时，加上日期前缀
  if [[ -z "$OUT_FILE" ]]; then OUT_FILE="99.log/${TODAY}-${JOB_NAME}.out"; fi
  if [[ -z "$ERR_FILE" ]]; then ERR_FILE="99.log/${TODAY}-${JOB_NAME}.err"; fi
  
  mkdir -p "$(dirname "$OUT_FILE")" "$(dirname "$ERR_FILE")"

  local R_STRING="rusage[mem=${MEM}G]"
  if [[ ${GPUS} -gt 0 ]]; then
      R_STRING+=",ngpus_excl_p=${GPUS}"
  fi
  R_STRING+=" span[hosts=${HOSTS}]"

  echo "--> 🚀 提交作业,参数如下:"
cat << EOF
    📝 作业名称: ${JOB_NAME}
    🔄 队列    : ${QUEUE}
    💻 CPU核心 : ${CPUS}
    🧠 内存    : ${MEM}G
    🎮 GPU数量 : ${GPUS}
    🖥️  主机数  : ${HOSTS}
    📤 输出日志: ${OUT_FILE}
    📥 错误日志: ${ERR_FILE}
    📜 执行脚本: ${SCRIPT_TO_RUN}
EOF
  echo "--------------------------------------------------"

  csub -J "${JOB_NAME}" -q "${QUEUE}" -n "${CPUS}" \
       -R "${R_STRING}" \
       -o "${OUT_FILE}" -e "${ERR_FILE}" "bash ${SCRIPT_TO_RUN}"
}

#
# 卡片式/树状 cj 命令格式化函数 (终极定制版 V2)
#
# 功能:
# - 使用任务名称作为主标题，任务ID作为详细信息，更符合直觉。
# - 主标题颜色已更换为亮绿色。
# - 增加了丰富的 Emoji 和颜色，让界面生动、信息直观。
#
function cj_formatted() {
  local now
  now=$(date +%s)
  
  local cj_output
  cj_output=$(command cjobs "$@")
  
  if [ "$(echo "$cj_output" | sed '/^$/d' | wc -l)" -le 1 ]; then
      echo "✅ 没有正在运行或排队的任务。"
      return
  fi

  echo "$cj_output" | gawk -v now="$now" '
    BEGIN {
        # --- ANSI 颜色代码 (这是最终版) ---
        C_GREEN_B="\033[1;32m"  # 亮绿色 (粗体) - 用于主标题
        C_CYAN_B="\033[1;36m"   # 亮青色 (粗体) - 用于任务状态
        C_RESET="\033[0m"       # 重置所有颜色

        # 月份映射
        split("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", m, " ");
        for (i=1; i<=12; i++) M[m[i]] = i;
    }

    # 跳过原始表头，处理数据行
    NR > 1 {
        # 计算运行时间
        month_str=$8; day=$9; split($10, t, ":");
        year=strftime("%Y", now);
        datespec=sprintf("%d %d %d %d %d 0", year, M[month_str], day, t[1], t[2]);
        submit_ts=mktime(datespec);
        if (submit_ts > now) {
            datespec=sprintf("%d %d %d %d %d 0", year-1, M[month_str], day, t[1], t[2]);
            submit_ts=mktime(datespec);
        }
        duration = now - submit_ts;
        if (duration < 0) duration = 0;
        
        run_time_str = (duration < 86400) ? int(duration/3600)"h" : int(duration/86400)"d";

        # 根据任务状态选择 Emoji
        status_emoji = "⚙️"; # 默认符号
        if ($3 == "RUN")      { status_emoji = "🏃"; } 
        else if ($3 == "PEND")  { status_emoji = "⏳"; }
        else if ($3 == "DONE")  { status_emoji = "✅"; }
        else if ($3 == "EXIT")  { status_emoji = "❌"; }

        # --- 打印格式化的卡片 (这是最终版布局) ---
        # 主标题行: [任务名称] 状态 (运行时长)
        printf("%s[%s]%s %s %s%s (%s)%s\n", C_GREEN_B, $7, C_RESET, status_emoji, C_CYAN_B, $3, run_time_str, C_RESET);
        
        # 详细信息行: 任务ID, 用户, 队列, 主机路由
        printf("  ├─ 🆔  任务ID:   %s\n", $1);
        # printf("  ├─ 👤  用户:     %s\n", $2);
        # printf("  ├─ 👤  用户:     Xiang LI\n");
        printf("  ├─ 💻  队列:     %s\n", $4);
        # printf("  └─ 🔗  主机路由: %s -> %s\n", $5, $6);
        
        # 在每个卡片后打印一个空行作为分隔
        # print "";
    }
  '
}

# 模块加载成功标记
export ZSH_MODULE_CLUSTER_TOOLS_LOADED=1