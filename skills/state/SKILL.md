---
name: state
description: Save, resume or switch work state per ticket - .agent/state/<TICKET>.md says exactly where one ticket stopped (branch, commit, done vs not verified, open questions, next step), .agent/STATE.md indexes all work in progress, decisions go to the spec or DECISIONS.md. Checks every line against git, the PR and CI before writing. Use at the end of every work block, when the save-state hook asks, when switching tickets, and when someone asks "save state", "where did I stop?", "what was I doing on <ticket>?", "switch to <ticket>".
argument-hint: "[save | resume | switch <TICKET>]"
---

# State: $ARGUMENTS

The next session remembers nothing. These files are the only bridge, and a wrong state is worse than none: every line is checked at the source before it is written.

## Layout
```
.agent/STATE.md              index: one row per ticket in progress (first 20 lines load at session start)
.agent/state/<TICKET>.md     one ticket: where it stopped, next step (loaded automatically on its branch)
.agent/specs/<TICKET>.md     ticket-level decisions and open questions (the spec)
.agent/DECISIONS.md          project-wide decisions, one line each, newest first
```
The load-state-on-start hook finds the ticket file by its `branch:` line or the ticket key in the branch name, and warns when commits were made after it was written, when the branch was rebased, or when it is days old. For that to work, the header line must keep its exact format: `Updated: <date time> · branch: \`<branch>\` · commit: \`<sha>\``.

Work that is not on its own branch yet (a bug being reproduced before a branch exists) still gets a ticket file; its branch is whatever is checked out.

## Mode: save (default)

### 1. Which ticket
The ticket key from the argument, the branch name, or the work done in this session. Several tickets touched this session: save each one.

### 2. Facts at the source
Never from memory. Run what applies:
```bash
git branch --show-current; git rev-parse --short HEAD; git status --short
git log --oneline -5
git log @{u}..HEAD --oneline 2>/dev/null || echo "no upstream: not pushed"
gh pr view --json number,url,state,reviewDecision,statusCheckRollup 2>/dev/null   # PR, review, CI
xcrun simctl list devices booted; adb devices                                      # left running?
ls .agent/qa/<TICKET>/ 2>/dev/null; head -3 .agent/qa/<TICKET>/report.md 2>/dev/null
```

### 3. Rewrite `.agent/state/<TICKET>.md`
Start from `~/.claude/templates/state-ticket.md` the first time (the project's `.agent/` may also have a copy). Replace the whole file; it is the current state, not a diary. Under about 40 lines.
- **Stopped at**: the exact point, so someone can continue in one minute: "S-06 fixed on Android in `SavedListViewModel.kt`, unit test added, QA round 2 not run", not "working on saved items".
- **Next step**: one concrete action with the command or file.
- **Done**: precise verbs per platform, from the ladder in the global rules (builds / unit tests pass / verified on <sim or emulator> / QA passed / merged / in TestFlight). "Should work" is not a state.
- **Not verified**: what, and why.
- **Open questions**: copy from the spec with the default that was built and who decides. Never invent an answer.
- **Uncommitted / unpushed / PR / CI**: from step 2, as facts.
- **Notes**: only what code and git cannot tell: the command that finally worked, a trap, which test account has which data.
- No secrets, tokens or passwords; say where they are kept.

### 4. Update the index `.agent/STATE.md`
- One row per ticket in progress: ticket, branch, where it stopped (one line), next step, date. Add, update or remove rows; do not touch other rows except to fix a fact you just checked.
- A ticket that is merged and verified moves to "Recently finished" (keep three), and its ticket file is deleted or archived to `.agent/state/done/`.
- "Waiting on others" lists what blocks a ticket and from whom; "Left running on purpose" lists devices or servers you did not shut down, with why.
- Keep the whole "Resume here" part in the first 20 lines.

### 5. Decisions
- Decisions about one ticket (a default chosen, a gap closed, a row added after QA) go into that ticket's spec: open questions or "Changes after agreement".
- Decisions that outlive the ticket (an approach for the whole app, a library, a convention) go into `.agent/DECISIONS.md`, one line at the top: `- YYYY-MM-DD: <decision> because <reason>. (<who decided>)`. Never rewrite old lines; a reversal is a new line.

### 6. Confirm
One line per ticket: "Saved <ticket>: stopped at <…>, next <…>." Plus index rows added or removed and decisions logged.

## Mode: resume ("where did I stop?")
1. Read the ticket file for the current branch (or the one named) and the index.
2. Check it against the source: `git log --oneline <state commit>..HEAD`, `git status --short`, the PR and CI (`gh pr view`), the QA report date. Read the warnings the load-state-on-start hook added at session start.
3. Answer in five lines or fewer: where it stopped, what changed since (commits, CI, review comments), the next step. If the file and git disagree, say which one you trust and why, and fix the file.

## Mode: switch <TICKET>
1. Save the current ticket (mode save), including uncommitted work: commit it on its branch as WIP only if the person agrees; otherwise list it under "Uncommitted".
2. Check out the other ticket's branch, then resume it (mode resume).
3. Never carry uncommitted changes from one ticket's branch into another.
