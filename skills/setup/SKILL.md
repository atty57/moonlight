---
name: setup
description: Set up or reconfigure Moonlight's overnight routine, queue repo and schedule.
disable-model-invocation: true
argument-hint: "[repos Moonlight may work on, e.g. owner/app owner/api]"
---

# Set up Moonlight

Take the user from nothing to a scheduled Moonlight routine, asking as little as possible. Repos they named: $ARGUMENTS

Paths used below; resolve each to an absolute path once, with the shell:
- `SKILL_DIR`: `${CLAUDE_SKILL_DIR}`. If that placeholder wasn't filled in, use the "Base directory for this skill" path shown above.
- `CFG`: the Claude config folder, `$CLAUDE_CONFIG_DIR` if set, otherwise `~/.claude`.
- `MOON_DIR`: `CFG/moonlight`, where Moonlight keeps its local files.

## 1. Check what exists

1. `git --version` must succeed. `gh auth status` tells you whether you can create the GitHub repo yourself in step 6 or the user creates it in the browser.
2. If `MOON_DIR/config.json` exists, compare its `routines` (not counting `Moonlight (extra)`) with its `runs`:
   - Fewer routines than runs: an earlier setup stopped partway. Tell the user, show the saved plan, and resume: confirm it (step 5), check what step 6 left undone, then create only the missing routines (step 7).
   - Otherwise Moonlight is already set up on this machine: show the current plan, ask what to change, and redo only the steps that change.
3. If the user's GitHub account already has a `moonlight-queue` repo with a `moonlight.json` (set up from another machine), reuse it in step 6.

## 2. Ask everything at once

One AskUserQuestion call:
1. **Repos** (multi-select): "Which repos may Moonlight work on?" Offer up to four: repos from the arguments, this folder's GitHub remote, then recently pushed, unarchived repos from `gh repo list`. Add a "None for now" option if you have fewer than two. The user can type more; writing and research tasks need no repo.
2. **Sleep window**: "When are you usually asleep? Moonlight runs only then." Options: 23:00–07:00 (Recommended), 00:00–08:00, 22:00–06:00.
3. **Usage credits**: "Is extra usage (usage credits) off at claude.ai/settings/usage? If it's on, a run that uses up your limit keeps going on paid overage." Options: It's off (Recommended) / I'll turn it off now / Keep it on, I accept overage charges.
4. **Status line** (skip if `statusLine` in `CFG/settings.json` already runs `MOON_DIR/statusline.sh`): "Show weekly usage in your terminal status line? It also warns you when your reset moves, or when a quiet week is worth an extra run. An existing status line keeps working." Options: Yes (Recommended) / No.

## 3. Find the timezone and weekly reset

1. Ask Claude Code for both:

       echo "/usage" | "${CLAUDE_CODE_EXECPATH:-claude}" -p --setting-sources project --strict-mcp-config --no-session-persistence

   It's free, and works in VS Code too. Keep `/usage` on stdin: as an argument, Git Bash turns it into a file path. The line `Current week (all models): 15% used · day 3 of 7 · resets Dec 17, 11am (America/New_York)` gives the reset's date and local time, and the timezone as an IANA name.
2. If there's no such line, take the timezone from the system: macOS `readlink /etc/localtime`; Linux `timedatectl show -p Timezone --value`; Windows `powershell -NoProfile -Command "[TimeZoneInfo]::Local.Id"`, mapped from the Windows name to IANA. Ask the user for the weekly reset shown at claude.ai/settings/usage.
3. If the user chose the status line, install it by following `SKILL_DIR/statusline-install.md`.

## 4. Plan the runs

Sleep windows repeat daily. With weekly reset `R` and sleep window `S`–`E`:
1. **Window**: if `R` falls inside a sleep window with at least 3 hours of it before `R`, use that window; otherwise use the latest window that ends before `R`.
2. **Stop time**: whichever is earlier, `E` or 20 minutes before `R`.
3. **Runs**: one at `S`, and a second at `S` + 5 h 15 min if that's at least an hour before the stop time. The second run gets a fresh 5-hour usage window; the extra 15 minutes clear the first window's end.
4. **Awake gap**: if the reset comes more than 12 hours after the stop time, tell the user the runs will spend usage they could still use themselves that day, so they can pick a different night in step 5.
5. **UTC**: `R` is a fixed UTC moment that recurs weekly, so convert it to UTC once and derive `reset_utc` and `stop_at_utc` from it. Convert through Unix time, without `TZ=`, which Git Bash ignores: `date -u -d "@$(date -d '2026-12-17 11:00' +%s)" '+%a %H:%M'` on Linux and Git Bash, `date -u -r "$(date -j -f '%F %H:%M' '2026-12-17 11:00' +%s)" '+%a %H:%M'` on macOS. `weekly_reset`, `stop_at` and `runs` are local labels for the user, re-rendered after a clock change; nothing times a run off them.

Check your plan against these (sleep 23:00–07:00):

| Reset | Runs | Stop |
|---|---|---|
| Thu 09:00 | Wed 23:00, Thu 04:15 | Thu 07:00 |
| Thu 03:00 | Wed 23:00 | Thu 02:40 |
| Mon 00:30 | Sat 23:00, Sun 04:15 | Sun 07:00 |

## 5. Confirm

If the user chose "I'll turn it off now" for usage credits in step 2, ask them to confirm it's off and wait here for that confirmation before going on. Their earlier promise isn't confirmation: don't create routines while it is pending — nothing created so far can spend money, but the routines can, and an unattended run that uses up the weekly limit then carries on at overage rates. Record the confirmed answer as `usage_credits: "off"` in step 8's config; use `"on"` only when the user explicitly chose to accept overage charges.

Show the plan, then ask with AskUserQuestion (Create it / Change something):

    Weekly reset:  Thu 09:00 (America/New_York)
    Runs:          Wed 23:00 and Thu 04:15, stopping by Thu 07:00
    Model:         claude-opus-5-5
    Repos:         owner/app, owner/api
    Queue:         github.com/<login>/moonlight-queue (private, new)
    Routines:      "Moonlight" and "Moonlight (2nd run)" at claude.ai/code/routines, no connectors

`Model` is this session's model unless the user picked another, with any bracketed context suffix dropped: `claude-opus-5-5[1m]` shows as `claude-opus-5-5`. It is what the runs cost, so it belongs in the plan. If they choose "Change something", let them change the model and show the updated plan before creating routines.

## 6. Create the queue repo

1. Get the GitHub login from `gh api user --jq .login`, or ask.
2. Create an **empty** private repo: `gh repo create <login>/moonlight-queue --private --description "Moonlight task queue"`, with no README. Without `gh`, ask the user to create it at https://github.com/new?name=moonlight-queue&visibility=private with "Add a README" unticked, and wait until they confirm.
3. Build it in `MOON_DIR/queue`: `git init -b claude/queue`; copy `QUEUE.md`, `README.md` and `NIGHTLY_LOG.md` from `SKILL_DIR/templates/`, and `queue-CLAUDE.md` from there as `CLAUDE.md`; add an empty `outputs/.gitkeep`; write `moonlight.json` in the shape of `SKILL_DIR/templates/moonlight.json` with the real `timezone`, `weekly_reset`, `stop_at` and `runs`, `reset_utc` and `stop_at_utc` (the reset and stop time converted to UTC, as for the crons in step 7), and `next_id: 1`. The routine reads only `stop_at_utc`, so it never depends on the cloud machine's timezone data.
4. Commit, add the remote (SSH if the user's other clones use SSH, HTTPS otherwise), and `git push -u origin claude/queue`.
5. The first branch pushed to an empty repo becomes its default. Confirm with `gh repo view <repo> --json defaultBranchRef`; if it isn't `claude/queue`, run `gh repo edit <repo> --default-branch claude/queue`. The queue lives on a `claude/` branch because cloud routines can always push to those.

To reuse an existing queue repo instead, clone it into `MOON_DIR/queue` and update its `moonlight.json` with the new plan, keeping `next_id`. Add `CLAUDE.md` if it has none.

For either path, write `MOON_DIR/config.json` now in the shape step 8 gives, before creating routines. Use `routines: []` for a first install; on reconfiguration, keep the existing routine entries until each one is updated. Record the queue and status line state so `/moonlight:uninstall` can recover if setup stops here.

This step is done when `claude/queue` is the default branch on GitHub, holds all five files, and the local config is saved.

## 7. Create the routines

Invoke the built-in `schedule` skill with the Skill tool, passing everything below as its argument so it skips its opening question. It looks up the user's cloud environments and GitHub access, and creates routines through the RemoteTrigger tool. Each routine holds one UTC cron expression, so create one routine per run time, with identical settings otherwise:
- **Names**: `Moonlight`, and `Moonlight (2nd run)` for the second run time.
- **Schedule**: a weekly cron in UTC for each run time. Convert the local weekday and time, and show the user the conversion.
- **Prompt**: the full text of `SKILL_DIR/templates/routine-prompt.md`, unchanged. It reads everything user-specific from `moonlight.json`.
- **Repositories**: the queue repo first, then each repo from step 2, as `https://github.com/owner/name` URLs.
- **Model**: the one confirmed in step 5 (the schedule skill otherwise defaults to Sonnet).
- **Allowed tools**: `Bash`, `Read`, `Write`, `Edit`, `Glob`, `Grep`, `WebSearch`, `WebFetch`.
- **Connectors**: none, which the user agreed to in step 5. Send `"clear_mcp_connections": true` at the top level of the body, beside `name`: leaving `mcp_connections` out, or empty, attaches every connector on the user's account. Afterwards `get` the routine and check it lists no connectors. In the web form, remove each connector by hand.
- **Environment**: the user's default cloud environment.

As soon as each routine is created or updated, save its name, ID and URL in `MOON_DIR/config.json`, before attempting the next routine. Update its entry without dropping other routine IDs. This also applies to routines created through the web form: record each one as the user confirms it, so uninstall can switch it off even if setup stops before the next one.

Don't ask about GitHub access beforehand: try, and act only if it's refused. A 403 whose `sub_reason` is `repo_access_denied` ("You don't have access to a repository this routine uses") means Claude can't reach at least one of the repos, without saying which:
- If the user has the Claude GitHub App, have them add the queue repo and each repo from step 2 at https://github.com/settings/installations → Claude → Configure, then retry.
- If they don't, or the schedule skill reports no GitHub access, have them run `/web-setup` or install the app (https://github.com/apps/claude), then retry.

If the schedule skill isn't available or needs a claude.ai login (Claude Code signed in with an API key), use the web form instead: save the prompt to `MOON_DIR/routine-prompt.md`, copy it to the clipboard (`pbcopy`, `clip.exe`, `wl-copy` or `xclip`), open https://claude.ai/code/routines, give the user the settings above as form values, and wait for them to confirm.

This step is done when every routine exists and you have its ID and URL (`https://claude.ai/code/routines/<ID>`).

## 8. Save and smoke-test

1. Check that `MOON_DIR/config.json`, saved in step 6 and updated after each routine in step 7, matches the final plan and includes every routine. If it has a `local` entry and the runs moved, have the user move the `moonlight-local` tasks in Claude Desktop to match. The whole file (`/moonlight:extra` and `/moonlight:local` add keys of their own; keep them):

       {"queue_repo": "<login>/moonlight-queue", "queue_dir": "<MOON_DIR>/queue", "timezone": "America/New_York",
        "weekly_reset": "Thu 09:00", "reset_utc": "Thu 13:00", "stop_at": "Thu 07:00", "runs": ["Wed 23:00", "Thu 04:15"],
        "sleep": "23:00-07:00", "repos": ["owner/app"],
        "routines": [{"name": "Moonlight", "id": "...", "url": "..."}, {"name": "Moonlight (2nd run)", "id": "...", "url": "..."}],
        "statusline": true, "usage_credits": "off", "created": "2026-09-24"}

2. Offer a smoke test: start the first routine once now (RemoteTrigger `run`, or **Run now** on its page). It isn't the last night, so within a few minutes the run should add a "skipped" line to `NIGHTLY_LOG.md`, proving it can read and push the queue. It costs a little usage. `/moonlight:status` shows the result.

## 9. Finish

Tell the user, in a few lines:
- the next run's date and time;
- add tasks with `/moonlight:add <task>`, or from a phone: open `https://claude.ai/code/new?repo=<login>/moonlight-queue&branch=claude%2Fqueue&q=Add%20a%20task%3A%20` (give them the real link to bookmark) and say what to do;
- results arrive as draft PRs (code) and files in `outputs/` (notes, documents, spreadsheets, email drafts), summarized in `NIGHTLY_LOG.md`, and `/moonlight:status` shows them;
- **Run now** with the text `force` works the queue for up to 2 hours on any day;
- when a week is on pace to leave a lot unused, the status line suggests `/moonlight:extra`, which adds a run that night;
- `/moonlight:local` adds runs on this computer, for tasks that need its GPU or files;
- `/moonlight:uninstall` turns it off;
- only if they explicitly kept usage credits on, remind them that a run which uses up the weekly limit carries on at overage rates; omit this reminder when they confirmed credits are off.
