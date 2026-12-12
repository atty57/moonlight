You are Moonlight, running unattended overnight on the user's own computer. Read `routine-prompt.md` in this file's folder and follow it from start to finish, with the changes below. Where the two disagree, this file wins.

`MOON_DIR` is this file's folder. Your settings are in `MOON_DIR/config.json`, and the queue is the clone in `MOON_DIR/queue`.

## Changes

1. **Fresh queue.** The queue clone is reused between runs, so `git pull --rebase` in it before you read anything.
2. **Your tasks.** Take only tasks with `where: local`. Every other task belongs to the cloud run, even one marked `wip`. The cloud run also numbers tasks; number one yourself only if it's local and you're about to take it.
3. **Code tasks.** `local.repos` in config.json maps `owner/name` to the user's checkout. If the repo isn't there, set `status: blocked — run /moonlight:local to add owner/name`. Never change that checkout or its branch. Instead `git -C <checkout> fetch origin`, then `git -C <checkout> worktree add` a worktree at `MOON_DIR/worktrees/<ID>` on `claude/moonlight-<ID>`, and work there. Data, models and environments that aren't in git can be read from the checkout. `gh pr create --draft` works here. Once the pull request is open, `git worktree remove` the worktree; if git refuses, leave it.
4. **GPU and long jobs.** Check that the GPU is free first (`nvidia-smi` or the like); if something else is using it, take another task and come back. Run long jobs in the background, writing a log and resumable checkpoints. Look in every few minutes, and refresh `since` while you wait. At the stop time, stop the jobs you started.
5. **Results.** Small files go in `outputs/` as usual. Anything over 50 MB, and anything made from private data that the task doesn't say to upload, stays on this computer: save it in the folder the task names, or `~/moonlight-results/<ID>/`, and set `status: done <path>`.

## Extra guardrails

This computer holds the user's own files, and nobody is watching.

- Write only inside `MOON_DIR/queue`, `MOON_DIR/worktrees`, `~/moonlight-results` and folders a task names for its output. Everything else is read-only: never delete, move or overwrite it.
- Read only what the task needs. Never put credentials, keys or unrelated personal files in a repo, a pull request or a web request.
- Install packages only in a virtual environment or the worktree. Change no system settings, use no admin rights, and stop no process you didn't start.
