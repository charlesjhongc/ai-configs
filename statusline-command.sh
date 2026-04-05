#!/bin/bash
input=$(cat)

MODEL=$(echo "$input" | jq -r '.model.display_name')
DIR=$(echo "$input" | jq -r '.workspace.current_dir')
COST=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
DURATION_MS=$(echo "$input" | jq -r '.cost.total_duration_ms // 0')
CYAN='\033[36m'; GREEN='\033[32m'; YELLOW='\033[33m'; RED='\033[31m'; RESET='\033[0m'; MUSTARD='\033[38;5;178m'

# Pick bar color based on context usage
if [ "$PCT" -ge 90 ]; then BAR_COLOR="$RED"
elif [ "$PCT" -ge 70 ]; then BAR_COLOR="$YELLOW"
else BAR_COLOR="$GREEN"; fi

FILLED=$((PCT / 10)); EMPTY=$((10 - FILLED))
printf -v FILL "%${FILLED}s"; printf -v PAD "%${EMPTY}s"
BAR="${FILL// /█}${PAD// /░}"

MINS=$((DURATION_MS / 60000)); SECS=$(((DURATION_MS % 60000) / 1000))

BRANCH=""
DISPLAY_DIR="$DIR"
if ! git -C "$DIR" rev-parse --git-dir > /dev/null 2>&1; then
  DISPLAY_DIR=$(echo "$input" | jq -r '.workspace.project_dir')
elif [ "$(basename "$(dirname "$DIR")")" = ".worktrees" ]; then
  # Inside a .worktrees/<name> directory — show repo root name + branch
  DISPLAY_DIR=$(basename "$(dirname "$(dirname "$DIR")")")
  BRANCH=" | 🌿 $(git -C "$DIR" branch --show-current 2>/dev/null)"
else
  DISPLAY_DIR="${DIR##*/}"
  BRANCH=" | 🌿 $(git -C "$DIR" branch --show-current 2>/dev/null)"
fi

echo -e "${CYAN}[$MODEL]${RESET} 📁 ${DISPLAY_DIR}$BRANCH"
COST_FMT=$(printf '$%.2f' "$COST")
SESSION_ID=$(echo "$input" | jq -r '.session_id // empty')
SESSION_PREFIX=""
[ -n "$SESSION_ID" ] && SESSION_PREFIX="${MUSTARD}🗞️ ${SESSION_ID}${RESET} | "
AGENT_NAME=$(echo "$input" | jq -r '.agent.name // empty')
AGENT_PREFIX=""
[ -n "$AGENT_NAME" ] && AGENT_PREFIX="${GREEN}🤖 [${AGENT_NAME}]${RESET} | "
TOTAL_IN=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')
TOTAL_OUT=$(echo "$input" | jq -r '.context_window.total_output_tokens // empty')
TOKEN_SUFFIX=""
[ -n "$TOTAL_IN" ] && [ -n "$TOTAL_OUT" ] && TOKEN_SUFFIX=" | 📊 in:${TOTAL_IN} out:${TOTAL_OUT}"
echo -e "${AGENT_PREFIX}${SESSION_PREFIX}${BAR_COLOR}${BAR}${RESET} ${PCT}% | ${YELLOW}${COST_FMT}${RESET} | ⏱️ ${MINS}m ${SECS}s${TOKEN_SUFFIX}"
