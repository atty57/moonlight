#!/usr/bin/env bash
# The status line should suggest /moonlight:extra only when it would help.
# Run from the repo root with CLAUDE_CONFIG_DIR set to a scratch folder.
set -euo pipefail
moon="${CLAUDE_CONFIG_DIR:?set this to a scratch folder}/moonlight"
mkdir -p "$moon/queue"

utc() { date -u -d "@$1" "$2"; }

# check <yes|no> <what> <used %> <hours to reset> [extra_until_utc]
check() {
  reset=$(( $(date +%s) + $4 * 3600 ))
  printf '{"reset_utc":"%s","extra_until_utc":"%s"}' "$(utc "$reset" '+%a %H:%M')" "${5:-}" > "$moon/config.json"
  out=$(printf '{"model":{"display_name":"M"},"rate_limits":{"seven_day":{"used_percentage":%s,"resets_at":%s}}}' "$3" "$reset" |
    bash skills/setup/scripts/statusline.sh)
  case "$out" in *"/moonlight:extra"*) got=yes ;; *) got=no ;; esac
  if [ "$got" != "$1" ]; then echo "FAIL: $2 (wanted $1): $out"; exit 1; fi
  echo "ok: $2: $out"
}

# The template's example task sits in a comment, so on its own it isn't work.
cp skills/setup/templates/QUEUE.md "$moon/queue/QUEUE.md"
check no  "empty queue" 20 60

printf '\n## MOON-1: Real task\n- status: todo\n' >> "$moon/queue/QUEUE.md"
check yes "quiet week" 20 60
check yes "fractional usage" 20.7 60
check yes "nothing used" 0 60
check no  "busy week" 60 60
check no  "too early to tell" 5 100
check no  "regular run is close" 20 30
check no  "extra run already scheduled" 20 60 "$(utc $(( $(date +%s) + 7200 )) '+%Y-%m-%d %H:%M')"
check yes "last extra run is over" 20 60 "$(utc $(( $(date +%s) - 7200 )) '+%Y-%m-%d %H:%M')"
