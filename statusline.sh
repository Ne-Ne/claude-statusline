#!/usr/bin/env bash
# Claude Code status line — model, live context-window usage (bar + %),
# token counts, git branch, current plan (clickable), a usage-dashboard
# quick-link, session cost (API-key sessions only), and duration.
# Receives session JSON on stdin. Docs: https://code.claude.com/docs/en/statusline.md

input=$(cat)

# --- extract fields (with safe defaults) -------------------------------------
model=$(printf '%s' "$input" | jq -r '.model.display_name // "?"' | sed -E 's/ *\(.*\)//')
pct=$(printf '%s'  "$input" | jq -r '.context_window.used_percentage // 0')
winsize=$(printf '%s' "$input" | jq -r '.context_window.context_window_size // 0')
exceeds=$(printf '%s' "$input" | jq -r '.exceeds_200k_tokens // false')
# tokens currently held in the context window (input + both cache buckets)
used=$(printf '%s' "$input" | jq -r '
  (.context_window.current_usage.input_tokens // 0)
  + (.context_window.current_usage.cache_creation_input_tokens // 0)
  + (.context_window.current_usage.cache_read_input_tokens // 0)' )
if [ "${used:-0}" -eq 0 ]; then
  used=$(printf '%s' "$input" | jq -r '.context_window.total_input_tokens // 0')
fi
cost=$(printf '%s'   "$input" | jq -r '.cost.total_cost_usd // 0')
dur_ms=$(printf '%s' "$input" | jq -r '.cost.total_duration_ms // 0')
cwd=$(printf '%s'    "$input" | jq -r '.workspace.current_dir // .cwd // empty')
transcript=$(printf '%s' "$input" | jq -r '.transcript_path // empty')

# API key in use? env vars are inherited by this subprocess; gates the cost segment
api_key=""
if [ -n "${ANTHROPIC_API_KEY:-}" ] || [ -n "${ANTHROPIC_AUTH_TOKEN:-}" ]; then api_key=1; fi

# pct -> integer
pct=$(awk -v n="$pct" 'BEGIN{printf "%d", n+0.5}')
[ "$pct" -lt 0 ] && pct=0
[ "$pct" -gt 100 ] && pct=100

# --- colors ------------------------------------------------------------------
RESET='\033[0m'; DIM='\033[2m'; BOLD='\033[1m'
CYAN='\033[36m'; MAG='\033[35m'; YEL='\033[33m'; GRN='\033[32m'; RED='\033[31m'
sep="${DIM}·${RESET}"

if   [ "$pct" -ge 80 ]; then barcol="$RED"
elif [ "$pct" -ge 50 ]; then barcol="$YEL"
else                         barcol="$GRN"
fi

# --- context bar (10 segments) ----------------------------------------------
filled=$(( (pct + 5) / 10 ))
[ "$filled" -gt 10 ] && filled=10
bar=""
for ((i = 0; i < 10; i++)); do
  if [ "$i" -lt "$filled" ]; then bar+="█"; else bar+="░"; fi
done

# --- humanize token counts ---------------------------------------------------
human() {
  awk -v n="$1" 'BEGIN{
    if (n >= 1000000) printf "%.1fM", n/1000000;
    else if (n >= 1000) printf "%dk", n/1000;
    else printf "%d", n;
  }'
}
used_h=$(human "$used")
win_h=$(human "$winsize")

# --- cost + duration ---------------------------------------------------------
cost_h=$(awk -v c="$cost" 'BEGIN{printf "$%.2f", c}')
dur_h=$(awk -v ms="$dur_ms" 'BEGIN{
  s = int(ms/1000);
  if (s >= 3600) printf "%dh%dm", int(s/3600), int((s%3600)/60);
  else if (s >= 60) printf "%dm", int(s/60);
  else printf "%ds", s;
}')

# --- current plan (session-accurate, from the transcript) --------------------
plan_seg=""
if [ -n "$transcript" ] && [ -f "$transcript" ]; then
  plan_path=$(grep -oE '/[^" ]*\.claude/plans/[^" ]*\.md' "$transcript" 2>/dev/null | tail -1)
  if [ -n "$plan_path" ]; then
    # a "~/.claude/plans/x.md" mention greps as "/.claude/plans/x.md" — restore $HOME
    if [ ! -f "$plan_path" ] && [[ "$plan_path" == /.claude/plans/* ]]; then
      plan_path="${HOME}${plan_path}"
    fi
    if [ -f "$plan_path" ]; then
      plan_name=$(basename "$plan_path" .md)
      osc_open="\033]8;;file://${plan_path}\033\\\\"   # OSC 8 hyperlink start (ST = ESC \)
      osc_close="\033]8;;\033\\\\"                     # OSC 8 hyperlink end
      plan_seg="  ${CYAN}📋 ${osc_open}${plan_name}${osc_close}${RESET}"
    else
      # plan referenced but the document isn't on disk yet (still planning)
      plan_seg="  ${CYAN}📋 ${DIM}planning…${RESET}"
    fi
  fi
fi

# --- git branch + dirty ------------------------------------------------------
git_seg=""
if [ -n "$cwd" ] && git -C "$cwd" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$cwd" rev-parse --abbrev-ref HEAD 2>/dev/null)
  dirty=""
  if [ -n "$(git -C "$cwd" status --porcelain 2>/dev/null)" ]; then dirty="*"; fi
  git_seg=" ${DIM}·${RESET} ${MAG}⎇ ${branch}${YEL}${dirty}${RESET}"
fi

# --- usage-dashboard quick-link (OSC 8 → opens in browser) -------------------
usage_url="https://console.anthropic.com/settings/usage"
usage_open="\033]8;;${usage_url}\033\\\\"
usage_close="\033]8;;\033\\\\"
usage_seg="${CYAN}⚙ ${usage_open}usage${usage_close}${RESET}"

# --- exceeds-200k warning ----------------------------------------------------
warn=""
if [ "$exceeds" = "true" ]; then warn=" ${RED}⚠${RESET}"; fi

# --- tail: cost (API-key sessions only), usage link, duration ----------------
tail_seg=" ${sep} "
if [ -n "$api_key" ]; then
  tail_seg="${tail_seg}${DIM}${cost_h}${RESET} ${sep} "
fi
tail_seg="${tail_seg}${usage_seg} ${sep} ${DIM}${dur_h}${RESET}"

# --- render ------------------------------------------------------------------
printf '%b' "${CYAN}◐ ${BOLD}${model}${RESET}  ${barcol}[${bar}] ${pct}%${RESET}${warn} ${DIM}${used_h}/${win_h}${RESET}${git_seg}${plan_seg}${tail_seg}"
