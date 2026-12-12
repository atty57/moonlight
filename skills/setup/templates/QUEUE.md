# Moonlight queue

On the last night before your weekly usage resets, Moonlight works through these tasks from top to bottom. Add tasks with `/moonlight:add`, from your phone by opening a Claude Code session on this repo and saying what you want done, or by editing this file directly.

Moonlight changes only the `status` lines: `todo` → `wip since <time>` → `pr <link>` for code, `done <file>` for everything else, or `blocked — <question>`. To answer a blocked task, put your answer in its `notes` and set `status` back to `todo`. Delete tasks once you've merged or used the result.

<!--
To add a task by hand, copy this block below the last task. Moonlight will number it.

## Short title
- status: todo
- repo: owner/name, or none for writing, research, spreadsheets and email drafts (results go to outputs/)
- where: local, if it needs your own computer's GPU or files (after /moonlight:local). Otherwise leave this line out.
- goal: What to do, in a sentence or two. Name the format if it isn't Markdown, e.g. a Word document.
- done when: Something checkable, e.g. `pytest tests/api` passes.
- notes: Constraints, files to look at, what to avoid. Optional.
-->
