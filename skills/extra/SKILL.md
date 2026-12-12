---
name: extra
description: Schedule one extra overnight Moonlight run, for a week with plenty of usage left.
disable-model-invocation: true
---

# Schedule an extra run

A cloud run can't see how much usage is left, so this is decided here, one night at a time.

1. **Check there's work.** Read `moonlight/config.json` in the Claude config folder (`$CLAUDE_CONFIG_DIR`, otherwise `~/.claude`). If it's missing, or lists fewer `routines` than `runs` (not counting `Moonlight (extra)`), tell the user to run `/moonlight:setup` and stop. Pull the queue (`git -C <queue_dir> pull --rebase --quiet`). If no `todo` or `wip` task is left apart from `where: local` ones, say there's nothing for a cloud run to do, suggest `/moonlight:add`, and stop.
2. **Check there's usage to spare.** Ask Claude Code, on stdin because Git Bash turns a `/usage` argument into a file path. It's free:

       echo "/usage" | "${CLAUDE_CODE_EXECPATH:-claude}" -p --setting-sources project --strict-mcp-config --no-session-persistence

   `Current week (all models): 15% used · day 3 of 7 · resets Dec 17, 11am (America/New_York)` gives the percentage used and the reset. The week's expected total is the percentage × 604800 / (604800 − seconds until the reset). Show it in one line, e.g. `31% used, on pace for 47% by Thu 09:00`. Under 60% is plenty. If it's higher, or there's no such line, ask whether to go ahead anyway. If `usage_credits` is `"on"`, warn that a run which reaches a limit carries on at overage rates, and ask.
3. **Pick the time.** `sleep` in config.json is the sleep window `S`–`E` in local time. The run starts at the next `S` that's at least 10 minutes away, and stops at `E` or 5 hours after `S`, whichever is earlier: one 5-hour usage window, so the user wakes up to a fresh one. If that's the night of the next regular run (the first entry in `runs`), say the regular run already covers it and stop. Convert both to UTC through Unix time, without `TZ=`: `date -u -d "@$(date -d '2026-12-13 23:00' +%s)" '+%F %H:%M'` on Linux and Git Bash, `date -u -r "$(date -j -f '%F %H:%M' '2026-12-13 23:00' +%s)" '+%F %H:%M'` on macOS.
4. **Tell the queue.** Set `"extra_until_utc": "<stop, YYYY-MM-DD HH:MM in UTC>"` in the queue's `moonlight.json`, commit (`moonlight: extra run until <stop> UTC`) and push; if the push is rejected, pull with rebase and push again. Do this before scheduling: without it the run decides it's the wrong night and exits.
5. **Schedule it** with the RemoteTrigger tool (load it with ToolSearch if it's deferred), with `run_once_at` set to the start as `YYYY-MM-DDTHH:MM:00Z`:
   - If config.json already lists a `Moonlight (extra)` routine, `update` it with `run_once_at` and `"enabled": true`.
   - Otherwise `get` the `Moonlight` routine and `create` one named `Moonlight (extra)` with the same `job_config`, rebuilt as step 6.1 of `../add/SKILL.md` describes with a fresh `uuid`, plus `run_once_at` and `"clear_mcp_connections": true`. Send no `cron_expression`. Add its name, ID and URL to `routines` in config.json.

   Without RemoteTrigger, ask the user to open the `Moonlight` routine at https://claude.ai/code/routines, and create a one-time copy named `Moonlight (extra)` with the same settings, no connectors, and that start time.
6. **Remember it.** Save the same `extra_until_utc` in config.json, so the status line stops suggesting a run until this one is over.
7. **Reply** with the start and stop in local time, the routine's link, and that switching it off there cancels the run.
