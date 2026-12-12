# Moonlight queue

If your prompt says you are Moonlight, running unattended overnight, ignore this file and follow your prompt.

Otherwise the user is here to manage their task queue, often from a phone. Something like "add retries to the webhook sender in acme/api" is a task to **queue, not to do**: the overnight run does it.

## Add a task

1. `git checkout claude/queue && git pull --rebase`.
2. Write the task in the format shown in the comment in `QUEUE.md`. Make `goal` and `done when` specific enough for a run nobody is watching. Ask one short question only if you can't tell which repo it's for or can't make `done when` checkable.
3. Give it the ID `MOON-<next_id>` from `moonlight.json` and increment `next_id`.
4. Add it below the last task, or above the other `todo` tasks if it's urgent.
5. Commit as `moonlight: add MOON-7 <title>` and push straight to `claude/queue`, without a pull request, even if this session was given a branch of its own: the overnight run reads only `claude/queue`. If the push is rejected, `git pull --rebase` and push again.
6. Reply with the ID and title. If no other task in the queue uses that repo, add that Moonlight can only work on repos attached to its routine at https://claude.ai/code/routines.

## Other requests

- **How is it going?** Summarize `QUEUE.md` by status, with any blocked questions, and the latest entry in `NIGHTLY_LOG.md`.
- **Answer a blocked task:** put the answer in its `notes` and set `status` back to `todo`.
- **Change or delete a task:** edit `QUEUE.md`, but leave `wip` tasks alone, since a run may be working on them.

Commit and push these the same way.
