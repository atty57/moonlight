---
name: local
description: Let Moonlight also run tasks on this computer overnight, for work that needs its GPU or local files. Turns local mode on, changes it, or turns it off.
disable-model-invocation: true
argument-hint: "[folders of repos it may use, or \"off\"]"
---

# Local mode

Cloud runs can't reach this computer. Local mode adds a scheduled task in the Claude Desktop app that takes only the queue's `where: local` tasks, on the same nights as the cloud runs. Request: $ARGUMENTS

`MOON_DIR` is `moonlight/` in the Claude config folder (`$CLAUDE_CONFIG_DIR`, otherwise `~/.claude`). Resolve it to an absolute path once, with the shell.

1. Read `MOON_DIR/config.json`. If it's missing, or lists fewer `routines` than `runs` (not counting `Moonlight (extra)`), tell the user to run `/moonlight:setup` first and stop. If they asked to turn local mode off, go to step 7.
2. Tell the user what it takes, and check they have it: the Claude Desktop app, open at run time on a computer that's awake, with the lid open. **Keep computer awake** in its settings prevents idle sleep. A run missed while it was asleep starts when it wakes, and exits by itself if the night is over. Also say plainly that these runs work on their real computer with nobody watching, limited by the prompt's rules and the permission mode, not by a cloud sandbox.
3. Ask which local checkouts code tasks may use: folders from the request, then this folder if it's a GitHub checkout. Get each one's `owner/name` from `git -C <folder> remote get-url origin`. None is fine: tasks with `repo: none` can still use the GPU and the files they name.
4. Copy `local-prompt.md` and `routine-prompt.md` from `../setup/templates/` (relative to this skill's folder) to `MOON_DIR`, and save `"local": {"repos": {"owner/app": "/path/to/app"}}` in config.json.
5. Create one Desktop scheduled task per entry in `runs`, named `moonlight-local` and `moonlight-local-2`:
   - **Instructions**: `Read <MOON_DIR>/local-prompt.md and follow it.`
   - **Folder**: `<MOON_DIR>/queue`
   - **Schedule**: weekly, on that run's day and local time.
   - **Model**: the one the cloud routines use.
   - **Permission mode**: Auto, or Accept edits if Auto isn't offered. Never Bypass permissions: the checks matter more here than in the cloud.

   In a Claude Desktop session, use its scheduled-task tools (look for them with ToolSearch). Anywhere else, give the user these values to enter themselves: Desktop's **Code** tab → **Scheduled** → **New task**, with **Only on this computer** turned on under **Advanced settings**. Wait until they confirm.
6. Ask them to click **Run now** on `moonlight-local` and stay for the first run. Within a few minutes it should add a "skipped" line to `NIGHTLY_LOG.md`, proving it can read and push the queue. If it asks for permission, **Always allow** stops that prompt from stalling a real night. Then tell them how to use it: `/moonlight:add <task> on my computer`, or `- where: local` in `QUEUE.md`.
7. **Turning it off**: pause or delete the `moonlight-local` tasks, with the same tools or on Desktop's **Scheduled** page. Then remove `local` from config.json, and tell the user about any `where: local` tasks still waiting in the queue.
