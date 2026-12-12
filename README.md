<p align="center">
  <img src="assets/logo.svg" width="128" height="128" alt="Moonlight logo: a crescent moon over a terminal prompt">
</p>

<h1 align="center">Moonlight</h1>

<p align="center">
  <strong>Give your leftover AI usage a night job.</strong>
</p>

<p align="center">
  <img alt="Version 0.2.0" src="https://img.shields.io/badge/version-0.2.0-7C5CFF">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-2EA043">
  <img alt="Status: beta" src="https://img.shields.io/badge/status-beta-E3B341">
</p>

Your weekly usage limit resets on a fixed day, and whatever you haven't used is gone. Moonlight spends it on your backlog: on the last night before your reset, a cloud agent works through your task queue while you sleep and leaves draft pull requests for the morning.

## How it works

```mermaid
flowchart LR
    A["You queue tasks<br/>/moonlight:add"] --> Q[("Private<br/>queue repo")]
    Q --> R["Last night before<br/>your weekly reset"]
    R --> W["Cloud agent works the queue,<br/>pushing after every step"]
    W --> M["Morning: draft PRs<br/>and a nightly log"]
```

A typical week, with a Thursday 09:00 reset and sleep from 23:00 to 07:00:

| When | What happens |
|---|---|
| Wed 23:00 | First run: finishes anything left half-done, then takes new tasks |
| Thu 04:15 | Second run, on a fresh 5-hour usage window |
| Thu 07:00 | Work is pushed, the log is written, runs stop |
| Thu 09:00 | Your weekly limit resets with nothing wasted |

Runs happen in the cloud, so your computer can be off. [Local mode](#local-mode) is the exception, for work that needs your GPU or files.

## Install

```
/plugin marketplace add atty57/moonlight
/plugin install moonlight@moonlight
/reload-plugins
```

Then run `/moonlight:setup`. It asks four questions (which repos, when you sleep, whether usage credits are off, whether to show usage in your status line) and does the rest:

1. Reads your weekly reset time from your status line's usage data, or asks you.
2. Plans the runs inside your sleep window on the last night before the reset.
3. Creates a private queue repo, `<you>/moonlight-queue`.
4. Schedules the runs as cloud routines.

## Queue work

```
/moonlight:add add retries to the webhook sender in acme/api
```

Moonlight turns the request into a task with a checkable finish line and adds it to `QUEUE.md` in your queue repo:

```markdown
## MOON-7: Add retries to the webhook sender
- status: todo
- repo: acme/api
- goal: Retry failed webhook deliveries up to 3 times with exponential backoff.
- done when: `pytest tests/webhooks` passes, including a new retry test.
```

**From your phone:** in the Claude app, tap **Code**, pick your `moonlight-queue` repo, and say what you want done. The session adds it to the queue instead of doing it. Setup gives you a link to bookmark. You can also edit `QUEUE.md` directly on GitHub.

**Not just code:** a task with `repo: none` can be research, writing, a Word document, a spreadsheet or an email draft. The result lands in the queue repo's `outputs/` folder. Email drafts are `.eml` files you open in your mail app; nothing is ever sent.

Each task moves from `todo` to `wip` to `pr <link>` (or `done <file>`). If a task needs you, it becomes `blocked — <question>`; answer in its notes and set it back to `todo`.

| Command | What it does |
|---|---|
| `/moonlight:setup` | First-time setup, or change repos, sleep hours and schedule |
| `/moonlight:add <task>` | Queue a task |
| `/moonlight:status` | Next run, weekly usage, queue progress, blocked questions, last run |
| `/moonlight:extra` | Add a run tonight, in a week with plenty of usage left |
| `/moonlight:local` | Also run tasks on this computer, or stop doing so |
| `/moonlight:uninstall` | Switch the routines off and restore your status line |

**Test it any day:** open the Moonlight routine, choose **Run now** and enter `force`. It works the queue for up to 2 hours.

## Extra runs

One or two runs can't use up a quiet week. When you're past the middle of the week, on pace to use under 60% of it, and tasks are waiting, your status line says so:

```
[Opus 5.5] 5h 12% · 7d 22% · resets Thu 09:00 · on pace for 35% this week, run /moonlight:extra
```

`/moonlight:extra` schedules one run for that night, for up to 5 hours. It's your call each time, because a cloud run can't see how much usage you have left.

## Local mode

Some work can't leave your computer: training on your GPU, or files that aren't on GitHub. Run `/moonlight:local` once, then queue it:

```
/moonlight:add fine-tune the classifier in ~/models/churn on my GPU and report the accuracy
```

These tasks are marked `where: local`. Cloud runs skip them, and a scheduled task in the Claude Desktop app picks them up on the same nights. The app has to be open and the computer awake. Code tasks use their own git worktree, so your checkout stays as you left it.

## Safety

- **Turn off usage credits (extra usage) in your plan's usage settings.** With them on, a run that uses up your limit keeps going on paid overage.
- Moonlight works on its own branches and only opens draft pull requests; it never merges. For a hard guarantee, protect your default branches with a GitHub ruleset that has no bypass list. Runs push with your GitHub access, so a rule you can bypass doesn't stop them.
- Setup attaches none of your connectors, so a run can reach only git and the cloud environment's default network allowlist. (Connectors an organization admin set up can still reach it.)
- Local mode is off until you turn it on. Its runs work on your real computer, not in a cloud sandbox. They're told to write only to the queue, their own worktrees and folders a task names, and Claude's permission checks stay on, but those are softer limits than a separate machine.
- Every run is an ordinary session you can open and read afterwards.
- Cloud routines are still a research preview, so check the nightly log after the first night.

## Requirements

- A Pro, Max, Team or Enterprise plan with cloud routines.
- A GitHub account with cloud access to your repos (run `/web-setup` once).
- git. The GitHub CLI (`gh`) is optional; with it, setup creates the queue repo for you.
- For automatic reset detection: a Pro or Max plan, on macOS, Linux, or Windows with Git Bash. Otherwise you type your reset time once.
- For local mode: the Claude Desktop app.

## FAQ

**What if I've already used everything?** The run hits the limit and stops. Nothing is charged unless usage credits are on.

**Why only the last night?** Earlier in the week you still need your usage yourself. By the last night, anything left is about to expire. In a quiet week, [extra runs](#extra-runs) use more of it.

**Can it touch my main branch?** It's instructed not to, and it only opens draft PRs. A GitHub ruleset that you can't bypass yourself makes that a hard rule.

**Is it only for code?** No. `repo: none` tasks cover research, writing, Word documents, spreadsheets and email drafts.

## Under the hood

- The routine prompt, [`routine-prompt.md`](skills/setup/templates/routine-prompt.md), is the same for everyone. Your settings live in `moonlight.json` in your queue repo.
- Each run checks the clock against its stop time and exits unless it's the last night. It resumes unfinished work, then takes tasks top to bottom, pushing after every step so a usage limit never loses work.
- The status line script saves only the rate-limit numbers, then hands off to your existing status line if you have one.

## License

MIT © 2026 Atharva Vichare
