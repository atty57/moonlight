# Install the Moonlight status line

Claude Code passes usage data (`rate_limits`) to status line commands. Moonlight's script runs the user's previous status line command if there was one, so their status line looks the same as before, or else prints a short usage line. It also compares the reset it sees with `reset_utc` in `MOON_DIR/config.json` and appends `⚠ reset moved, run /moonlight:status` when they are more than 30 minutes apart, on either status line; the routine can't see this for itself.

1. **Shell check.** The script needs bash. On Windows, continue only if Git Bash is installed (your Bash tool runs through it); otherwise skip this file and tell the user why.
2. Copy `SKILL_DIR/scripts/statusline.sh` to `MOON_DIR/statusline.sh` and make it executable. Confirm `echo '{}' | MOON_DIR/statusline.sh` prints a line.
3. Read `CFG/settings.json`; a missing file counts as `{}`.
4. If `statusLine` exists and its command isn't `MOON_DIR/statusline.sh`: save the whole `statusLine` object to `MOON_DIR/statusline.original.json`, and its `command` string, exactly, to `MOON_DIR/chain`.
5. Set `statusLine` to `{"type": "command", "command": "<MOON_DIR>/statusline.sh"}`, keeping `padding` and `refreshInterval` from the old object if it had them. Write the path with forward slashes; `~/.claude/moonlight/statusline.sh` works when `CFG` is `~/.claude`. Leave every other key untouched, and check the file still parses as JSON.

Status lines show only in the terminal, not in VS Code. Only Pro and Max logins send usage data, so on other plans the usage numbers and warnings stay hidden.
