---
name: status
description: Report on Moonlight's next run, weekly usage, queue and last results. Use when the user asks about Moonlight or what it did overnight.
---

# Moonlight status

1. Read `moonlight/config.json` in the Claude config folder (`$CLAUDE_CONFIG_DIR`, otherwise `~/.claude`). If it's missing, say Moonlight isn't set up on this machine and suggest `/moonlight:setup`. If it lists fewer `routines` than `runs` (not counting `Moonlight (extra)`), setup stopped partway: say which runs aren't scheduled and suggest `/moonlight:setup` to finish, and don't report those as the next run.
2. Pull the queue (`git -C <queue_dir> pull --rebase --quiet`), then read `moonlight.json`, `QUEUE.md` and the latest entries of `NIGHTLY_LOG.md`.
3. If the RemoteTrigger tool is available (load it with ToolSearch if it's deferred), check each routine's recent runs with `list_runs`, and read `get_run_log` for any that failed. Also convert each routine's UTC cron to local time and compare it with `runs`: a daylight-saving change shifts them by an hour, and if they differ, offer to update the cron. `Moonlight (extra)` runs once and has no cron: if its `run_once_at` is still ahead, it's the next run.
   `get` each routine too, since updating the plugin doesn't change routines that already exist:
   - If a scheduled routine isn't `enabled`, say it's off and why, from `suspension_reason` (for example, 72 hours without a GitHub connection), and offer to turn it back on with `update` and `{"enabled": true}`. Don't report it, or its `next_run_at`, as the next run. `Moonlight (extra)` turns itself off after its one run, so being off is normal for it.
   - If it lists any connectors, say so and offer to remove them with `update` and `{"clear_mcp_connections": true}`. Setup before 0.1.1 attached every connector on the account by mistake.
   - If its prompt differs from `../setup/templates/routine-prompt.md` (relative to this skill's folder), offer to replace it, rebuilding the whole `job_config` and reading it back as step 6 of `../add/SKILL.md` describes.

   Bring the files Moonlight copied up to date the same way: if the queue repo has no `CLAUDE.md`, offer to add it from `../setup/templates/queue-CLAUDE.md`. If config.json has `local`, copy `local-prompt.md` and `routine-prompt.md` from `../setup/templates/` to `moonlight/` again. If `statusline` is true, do the same with `../setup/scripts/statusline.sh`.
4. Ask Claude Code for this week's usage, on stdin because Git Bash turns a `/usage` argument into a file path. It's free:

       echo "/usage" | "${CLAUDE_CODE_EXECPATH:-claude}" -p --setting-sources project --strict-mcp-config --no-session-persistence

   `Current week (all models): 15% used · day 3 of 7 · resets Dec 17, 11am (America/New_York)` gives `used_percentage` and the reset. Turn the reset into Unix seconds, `resets_at`: `date -d '2026-12-17 11:00' +%s` on Linux and Git Bash, `date -j -f '%F %H:%M' '2026-12-17 11:00' +%s` on macOS. Without such a line, say usage isn't available and skip to step 5.

   Compare `resets_at` with `reset_utc` from `moonlight.json` in UTC (`date -u -d @<s> '+%a %H:%M'` on Linux and Git Bash, `date -u -r <s> '+%a %H:%M'` on macOS), not in local time: the reset is a fixed UTC moment, so a daylight-saving change moves its local label by an hour while `resets_at` stays put, and a local comparison then cries wolf every spring and autumn. If the two differ by more than 30 minutes the reset really has moved: say so and offer to re-plan with the setup skill's plan step, then update `moonlight.json`, config.json and the routine schedule, and have the user move any `moonlight-local` tasks in Claude Desktop to match. If they agree but the local rendering of `reset_utc` no longer matches `weekly_reset`, only the clocks changed: re-render `weekly_reset`, `stop_at` and `runs`, and offer the cron shift from step 3.
   If `moonlight.json` has no `reset_utc` at all (set up before it existed), write `resets_at` as its value, but don't classify anything from that: deriving the old plan's UTC reset would need local-to-UTC maths on a machine that may have no timezone database. Instead render `resets_at` in local time (bare `date -d @<s>`, the safe direction) and compare that with `weekly_reset`: if they disagree by any amount, offer the re-plan and let the user decide, since a reset that moved while the field was missing looks exactly like a clock change.
5. Report in a short block:
   - **Next run**: date, time and stop time, from the routines that are on. If every scheduled routine is off, say there's no next run until one is turned back on.
   - **This week**: e.g. `41% used · resets Thu 09:00`. If the week is on pace for under 60% (`used_percentage` × 604800 / (604800 − seconds until `resets_at`)), at least half of it has passed and cloud tasks are waiting, suggest `/moonlight:extra`.
   - **Queue**: counts by status; each `blocked` task with its question; `wip` tasks; `pr` tasks with links. If `where: local` tasks are waiting and config.json has no `local`, say they need `/moonlight:local`.
   - **Last run**: the latest log entry in a few lines, plus any failed routine run.
6. With `gh` available, check the `pr` links and offer to remove tasks whose PRs are merged or closed; offer IDs for hand-written tasks that lack one. Commit and push whatever the user accepts.
