#!/usr/bin/env bash
# ============================================================
# 每日简报自动生成脚本
# 定时：cron 每天早上 6:00 执行（0 6 * * *）
# 在脚本所在目录执行 briefing-playbook.md，日志写入 briefing-playbook/。
# cron 的 PATH 需包含 npx 和 node（pi）或 agy。
# ============================================================
set -uo pipefail

usage() {
    echo "用法：${0##*/} [--harness pi|agy]（默认 pi）"
}

case ${1-} in
    --harness) HARNESS=${2-}; shift ;;
    --harness=*) HARNESS=${1#*=} ;;
    -h|--help) usage; exit 0 ;;
    *) HARNESS=${1-pi} ;;
esac
if (( $# > 1 )) || [[ $HARNESS != pi && $HARNESS != agy ]]; then
    usage >&2
    exit 2
fi

PLAYBOOK_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
BRIEFING_DIR="$PLAYBOOK_DIR/briefing-playbook"
PLAYBOOK_FILE="$PLAYBOOK_DIR/briefing-playbook.md"
SKILLS_DIR="$PLAYBOOK_DIR/.agents/skills"
PI_CMD=(npx --yes --package=@earendil-works/pi-coding-agent pi)
AGY_CMD=(agy)

# 1) 载入用户环境，同时保留调用方为 harness 配置的 PATH。
CALLER_PATH=$PATH
[ -f "$HOME/.config/ai-env.sh" ] && . "$HOME/.config/ai-env.sh"

# 2) 两个 harness 共用项目技能的命令行工具。
export PATH="$SKILLS_DIR/miniflux/bin:$SKILLS_DIR/hn-briefing/bin:$SKILLS_DIR/polymarket/bin:$CALLER_PATH:$PATH"

mkdir -p "$BRIEFING_DIR" || exit 1
cd "$PLAYBOOK_DIR" || exit 1

TODAY=$(TZ=Asia/Shanghai date +%F)
LOG_FILE="$BRIEFING_DIR/run-$TODAY.log"
LOCK_FILE="$BRIEFING_DIR/briefing.lock"
TODAY_BRIEFING="$BRIEFING_DIR/briefing-$TODAY.md"

# 3) 幂等：今天的简报已经生成过就跳过，避免重复生成（想强制重跑先删掉该文件）
if [ -s "$TODAY_BRIEFING" ]; then
    echo "[$(date '+%F %T')] 今天的简报已存在（$TODAY_BRIEFING），本次跳过" >> "$LOG_FILE"
    exit 0
fi

# 4) 防重入：上一次还没跑完（如生成/推送耗时过长）就跳过本次
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
    echo "[$(date '+%F %T')] 上次执行尚未结束，本次跳过" >> "$LOG_FILE"
    exit 0
fi

{
    echo ""
    echo "============================================================"
    echo "[$(date '+%F %T')] 开始执行简报任务"
    echo "cwd:      $PLAYBOOK_DIR"
    echo "playbook: $PLAYBOOK_FILE"
    echo "harness:  $HARNESS"
    echo "============================================================"

    # 5) 使用所选 harness 非交互执行手册。
    case $HARNESS in
        pi)
            "${PI_CMD[@]}" --no-skills \
                --skill "$SKILLS_DIR/miniflux" \
                --skill "$SKILLS_DIR/hn-briefing" \
                --skill "$SKILLS_DIR/polymarket" \
                --provider axon --model deepseek-v4.1-flash \
                -p "@$PLAYBOOK_FILE"
            ;;
        agy)
            "${AGY_CMD[@]}" -p "请阅读并执行简报手册：$PLAYBOOK_FILE"
            ;;
    esac
    rc=$?

    echo ""
    echo "============================================================"
    echo "[$(date '+%F %T')] 执行结束 exit=$rc"
    echo "============================================================"
    exit $rc
} >> "$LOG_FILE" 2>&1
