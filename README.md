# mobile-agent-kit-dev

How developers on our native iOS and Android app work with Claude Code. You hand it a ticket; it reads the project's own rules, writes down what must work, builds it tests-first in small checked steps, runs it on a simulator and an emulator, has an independent tester check it, and opens the PR with the evidence. You review, decide and correct.

## What to say
Plain words, no commands.

| You say | What happens |
|---|---|
| "Start <ticket>." (or paste the ticket) | `feature`: writes the spec itself (what must work) → copies the closest existing feature → tests first → builds step by step → runs it on both platforms (states, dark mode, largest text, RTL) → `qa` agent → PR |
| "Fix <bug ticket>." | `bug-fix`: reproduce → is it a regression (git log, blame, bisect) → cause with evidence → failing test → fix → `qa` agent verifies on the old and new build |
| "Check it again." | the `qa` agent once more (feature and bug-fix already run it): PASS/FAIL with screenshots |
| "Where did I stop?" | `state`: picks the ticket up where it stopped, checked against git |
| "No, that's wrong: ... because ..." | fixes it and records a lesson |
| "Show my lessons." / "Forget the lesson about X." | `lesson` |
| "Prepare my machine." | `setup-machine`: what the `qa` agent needs, plus a smoke check |

## The agent learns from you
When the agent gets something wrong, **tell it what and why**. It records a one-line lesson and loads it at the start of every session after that, so the same mistake is unlikely to happen again. The same mistake twice makes the lesson sharper; three times, it proposes a test or check instead.

Lessons are personal: you teach your own agent (`.agent/LESSONS.md` for this project, `~/.claude/LESSONS.md` for how you work everywhere). Correct it every time; after a month the difference is large.

## What is installed
A **skill** is a checklist the agent follows when your request matches it. An **agent** is a second session with a fresh view and limited tools. A **hook** is a small script that runs automatically at a certain moment, whatever the agent decides.

| Name | What it does |
|---|---|
| `feature` (skill) | a ticket from spec to PR, on both platforms, checked by the `qa` agent |
| `bug-fix` (skill) | reproduce, find the cause with evidence, failing test, fix, verified by the `qa` agent |
| `spec` (skill) | *what must work*: acceptance criteria, states, variants, regression rows; the checklist you and the `qa` agent check against |
| `state` (skill) | where each ticket stopped and what comes next |
| `lesson` (skill) | turns a correction into a lesson; show, change or delete lessons |
| `setup-machine` (skill) | Node, the `agent-device` driver, a simulator and an emulator for the `qa` agent |
| `qa` (agent) | independent tester: builds your branch, runs every spec row on iOS and Android, screenshots as evidence; cannot change code |
| `load-state-on-start.sh` (hook) | at session start: where this branch's ticket stopped, checked against git |
| `load-lessons.sh` (hook) | at session start: your lessons |
| `block-secrets-and-wipes.sh` (hook) | stops secret files and values in commits and pushes, and `rm -rf ~` |
| `save-state-before-finish.sh` (hook) | code changed but the state did not: asks the agent to save it before finishing |
| `qa-read-only.sh` (hook) | keeps the `qa` agent from editing code, git or GitHub |

## Where files live
Installed once, for every project on this computer (global):
```
~/.claude/
├── CLAUDE.md              how the agent works with you
├── LESSONS.md             your lessons for every project (appears with the first one)
├── settings.json          the hooks are switched on here
├── skills/                feature, bug-fix, spec, state, lesson, setup-machine
├── agents/qa.md           the independent tester
├── hooks/                 load lessons and state, block secrets, keep the tester read-only, save state
└── templates/             spec, state, lessons, QA report
```
Made while you work, inside each app repo (local, never in git or a PR):
```
your-app/
└── .agent/
    ├── LESSONS.md          your lessons for this project
    ├── STATE.md            tickets in progress: where each stopped, next step
    ├── DECISIONS.md        project-wide decisions, one line each
    ├── state/<ticket>.md   one ticket in detail
    ├── specs/<ticket>.md   what the ticket must do, row by row
    └── qa/<ticket>/        QA report, screenshots, fix verdicts
```
The team's `CLAUDE.md`, `.claude/` and CI files are never edited by the kit. The team's rules always win.

## Install
1. Clone this repo anywhere. You need Xcode, Android Studio, `git` and `jq` (`brew install jq`); `gitleaks` is recommended (`brew install gitleaks`).
2. Open Claude Code in this folder and say "install this". It follows [INSTALL.md](INSTALL.md): copies the kit into `~/.claude` with backups, merges the hooks into your settings, runs the hook tests.
3. Restart Claude Code. Say "prepare my machine" once. Then open your app repo and say "set up this project from the mobile kit".

[HOW-IT-WORKS.md](HOW-IT-WORKS.md) explains the moving parts, for anyone who wants to change the kit. `tests/test-hooks.sh` checks every hook.
