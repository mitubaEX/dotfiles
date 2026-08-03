#!/bin/sh
# idle 以外 (working / needs-attention / done など) の agent だけを巡回してフォーカスする。
# usage: cycle-active-agent.sh [next|prev]
set -eu

DIRECTION="${1:-next}"
HERDR="${HERDR_BIN_PATH:-herdr}"
# herdr の custom command は最小限の PATH で起動されうるので jq は絶対パスを解決しておく
JQ=$(command -v jq || echo /opt/homebrew/bin/jq)

# pane_id 順に並べて巡回順を安定させる
CANDIDATES=$("$HERDR" agent list | "$JQ" -r '
  .result.agents
  | map(select(.agent_status != "idle"))
  | sort_by(.pane_id)
  | .[]
  | "\(.pane_id)\t\(.focused)"
')

[ -n "$CANDIDATES" ] || exit 0

COUNT=$(printf '%s\n' "$CANDIDATES" | wc -l | tr -d ' ')

# フォーカス中の候補の位置 (1-origin)。候補外 (idle にいる) 場合は 0。
CURRENT=$(printf '%s\n' "$CANDIDATES" | awk -F'\t' '$2 == "true" { print NR; exit } END { }')
CURRENT=${CURRENT:-0}

# agent focus 直後は list の focused 反映が遅れることがあり、連打すると同じ pane で
# 足踏みしてしまう。直前に自分が飛ばした pane を記録しておき、focused が拾えない
# ときのフォールバックにする。
STATE_FILE="${TMPDIR:-/tmp}/herdr-cycle-active-agent.last"
if [ "$CURRENT" -eq 0 ] && [ -r "$STATE_FILE" ]; then
  LAST=$(cat "$STATE_FILE")
  if [ -n "$LAST" ]; then
    CURRENT=$(printf '%s\n' "$CANDIDATES" | awk -F'\t' -v last="$LAST" '$1 == last { print NR; exit }')
    CURRENT=${CURRENT:-0}
  fi
fi

if [ "$DIRECTION" = "prev" ]; then
  # 候補外なら末尾から、そうでなければ一つ前 (先頭なら末尾へラップ)
  if [ "$CURRENT" -eq 0 ]; then
    TARGET_INDEX=$COUNT
  else
    TARGET_INDEX=$((CURRENT - 1))
    [ "$TARGET_INDEX" -lt 1 ] && TARGET_INDEX=$COUNT
  fi
else
  # 候補外なら先頭から、そうでなければ一つ後ろ (末尾なら先頭へラップ)
  if [ "$CURRENT" -eq 0 ]; then
    TARGET_INDEX=1
  else
    TARGET_INDEX=$((CURRENT + 1))
    [ "$TARGET_INDEX" -gt "$COUNT" ] && TARGET_INDEX=1
  fi
fi

TARGET=$(printf '%s\n' "$CANDIDATES" | sed -n "${TARGET_INDEX}p" | cut -f1)
[ -n "$TARGET" ] || exit 0

printf '%s' "$TARGET" > "$STATE_FILE"
exec "$HERDR" agent focus "$TARGET"
