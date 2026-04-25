#!/bin/bash
input=$(cat)

echo "$input" > /tmp/cc-statusline-input.json 2>/dev/null

C_RESET=$'\033[0m'
C_DIM=$'\033[2m'
C_BOLD=$'\033[1m'
C_RED=$'\033[31m'
C_GREEN=$'\033[32m'
C_YELLOW=$'\033[33m'
C_CYAN=$'\033[36m'
C_MAGENTA=$'\033[35m'
C_BLUE=$'\033[94m'
C_GRAY=$'\033[90m'

CWD=$(echo "$input" | jq -r '.cwd // .workspace.current_dir // "."')
BRANCH=$(cd "$CWD" 2>/dev/null && git branch --show-current 2>/dev/null)
[ -z "$BRANCH" ] && BRANCH="-"

MODEL=$(echo "$input" | jq -r '.model.display_name // .model.id // empty')

ACCOUNT=""
ACCOUNT_FILE="$HOME/.claude.json"
if [ -r "$ACCOUNT_FILE" ]; then
  email=$(jq -r '.oauthAccount.emailAddress // empty' "$ACCOUNT_FILE" 2>/dev/null)
  if [ -n "$email" ] && [ "$email" != "null" ]; then
    ACCOUNT="${email%%@*}"
  fi
fi

fmt_pct() {
  local v
  v=$(echo "$input" | jq -r "$1")
  if [ -n "$v" ] && [ "$v" != "null" ]; then
    LC_ALL=C printf "%.0f" "$v"
  fi
}

color_pct() {
  local p=$1
  if [ -z "$p" ]; then
    printf '%s' "$C_GREEN"
    return
  fi
  if [ "$p" -ge 80 ]; then
    printf '%s' "$C_RED"
  elif [ "$p" -ge 50 ]; then
    printf '%s' "$C_YELLOW"
  else
    printf '%s' "$C_GREEN"
  fi
}

get_remaining_secs() {
  local key=$1
  local resets_at now reset_ts secs
  resets_at=$(echo "$input" | jq -r ".rate_limits.${key}.resets_at // .rate_limits.${key}.reset_at // empty")
  if [ -n "$resets_at" ] && [ "$resets_at" != "null" ]; then
    now=$(date +%s)
    if [[ "$resets_at" =~ ^[0-9]+$ ]]; then
      reset_ts=$resets_at
    else
      reset_ts=$(date -d "$resets_at" +%s 2>/dev/null)
    fi
    if [ -n "$reset_ts" ]; then
      secs=$((reset_ts - now))
      if [ "$secs" -gt 0 ]; then
        echo "$secs"
        return
      fi
    fi
  fi
  secs=$(echo "$input" | jq -r ".rate_limits.${key}.resets_in_seconds // .rate_limits.${key}.remaining_seconds // empty")
  if [ -n "$secs" ] && [ "$secs" != "null" ]; then
    LC_ALL=C printf "%.0f" "$secs"
  fi
}

fmt_duration() {
  local s=$1
  [ -z "$s" ] && return
  [ "$s" -le 0 ] 2>/dev/null && return
  local d=$((s / 86400))
  local h=$(( (s % 86400) / 3600 ))
  local m=$(( (s % 3600) / 60 ))
  if [ "$d" -gt 0 ]; then
    echo "${d}d${h}h"
  elif [ "$h" -gt 0 ]; then
    echo "${h}h${m}m"
  else
    echo "${m}m"
  fi
}

CTX=$(fmt_pct '.context_window.used_percentage // .context.used_percentage // empty')
FIVE_H=$(fmt_pct '.rate_limits.five_hour.used_percentage // empty')
WEEK=$(fmt_pct '.rate_limits.seven_day.used_percentage // empty')

FIVE_H_REM=$(fmt_duration "$(get_remaining_secs five_hour)")
WEEK_REM=$(fmt_duration "$(get_remaining_secs seven_day)")

SEP="${C_GRAY}|${C_RESET}"

parts=()
[ -n "$MODEL" ] && parts+=("${C_MAGENTA}${MODEL}${C_RESET}")
[ -n "$ACCOUNT" ] && parts+=("${C_BLUE}@${ACCOUNT}${C_RESET}")
parts+=("${C_CYAN}${BRANCH}${C_RESET}")

if [ -n "$CTX" ]; then
  c=$(color_pct "$CTX")
  parts+=("${C_DIM}ctx${C_RESET} ${c}${CTX}%${C_RESET}")
fi

if [ -n "$FIVE_H" ]; then
  c=$(color_pct "$FIVE_H")
  if [ -n "$FIVE_H_REM" ]; then
    parts+=("${C_DIM}5h${C_RESET} ${c}${FIVE_H}%${C_RESET} ${C_DIM}(${FIVE_H_REM})${C_RESET}")
  else
    parts+=("${C_DIM}5h${C_RESET} ${c}${FIVE_H}%${C_RESET}")
  fi
fi

if [ -n "$WEEK" ]; then
  c=$(color_pct "$WEEK")
  if [ -n "$WEEK_REM" ]; then
    parts+=("${C_DIM}7d${C_RESET} ${c}${WEEK}%${C_RESET} ${C_DIM}(${WEEK_REM})${C_RESET}")
  else
    parts+=("${C_DIM}7d${C_RESET} ${c}${WEEK}%${C_RESET}")
  fi
fi

out=""
for p in "${parts[@]}"; do
  if [ -z "$out" ]; then
    out="$p"
  else
    out="${out} ${SEP} ${p}"
  fi
done
printf '%s\n' "$out"
