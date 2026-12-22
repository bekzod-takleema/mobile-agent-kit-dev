# How it works

A plain explanation of the moving parts, so you can change the kit without guessing.

## Three actors

```
  you                    Claude Code (the program)                 the model
  ───                    ─────────────────────────                 ─────────
  type a message  ──▶    builds the context:                ──▶    reads the context,
                         CLAUDE.md files, skill list,               answers with text
                         agent list, hook output,                   and/or tool calls
                         the conversation so far
                                                            ◀──    "run Bash: git push"
                         runs hooks, then the tool,
                         adds the result to the context     ──▶    reads the result,
                                                                    next tool call or answer
  sees the answer ◀──    no tool call in the answer = the turn is over (Stop)
```

- **You** talk.
- **Claude Code** is a normal program on your machine. It reads files, runs commands, and runs your hooks. It is deterministic: it does exactly what its config says.
- **The model** only ever sees text and only ever produces text. It cannot run anything itself; it asks Claude Code to run tools. It forgets everything between sessions except what is written in files.

## Memory is files
At the start of a session Claude Code loads, in this order:
1. `~/.claude/CLAUDE.md` (yours, every project)
2. `<project>/CLAUDE.md` and `<project>/.claude/CLAUDE.md` (shared with the team if committed)
3. `CLAUDE.local.md` (yours, this project, git-ignored)
4. The output of `SessionStart` hooks: this kit adds the state of the ticket on the current branch (`.agent/state/<TICKET>.md`), the top of the index `.agent/STATE.md`, warnings when git has moved past the state (new commits, a rebase, uncommitted changes, days of age), and **your lessons** (`~/.claude/LESSONS.md`, `.agent/LESSONS.md`)

That is all the model "remembers". If a lesson is not in one of these files, the next session will not know it. That is why the kit has a `state` skill (what is happening now) and a `lesson` skill (what it must not get wrong again).

## Lessons: how the agent gets better
```
you correct it ──▶ catch-corrections.sh notices ("no", "I told you", in English, Russian or Arabic)
                   └─▶ the model fixes the work, then the `lesson` skill writes one line:
                       "- Every list screen gets an empty state. Check: 0 items shows the placeholder. — blank list, 2026-12-22"
next session   ──▶ load-lessons.sh puts every line in front of the model before your first message
same mistake   ──▶ the line gets sharper (×2); at ×3 it proposes a test or check instead
```
Lessons are personal: each person teaches their own agent, per project (`.agent/LESSONS.md`) or everywhere (`~/.claude/LESSONS.md`). The more you correct and explain, the fewer mistakes it makes.

## Skills are loaded on demand
Each skill is a folder with a `SKILL.md`. Only its `name` and `description` sit in the context all the time. When your request matches a description ("start IOS-480" matches `feature`), the model loads the full file and follows it. That is why there are no commands to learn. So:
- the **description** decides *when* a skill is used; write it as "Use when ...";
- the **body** decides *how*; it costs context only while it is in use.

## Agents are a clean context
An agent (subagent) is a second model session with its own instructions (`~/.claude/agents/<name>.md`), its own tool list and often a different model. The main session sends it a brief; it works in a fresh context and returns only a summary.

```
main session ──brief──▶ qa agent (fresh context, cannot edit code)
             ◀─report── "FAIL: S-06 on Android, screenshots in .agent/qa/APP-142/"
```

The kit has one agent, `qa` (`agents/qa.md`), for **independence**: it did not write the code, so it does not assume it works. The `feature` and `bug-fix` skills launch it before anything is called done; it builds your branch, runs every spec row on a simulator and an emulator, and looks at a screenshot of each one.

## Hooks are scripts on events
A hook is a command Claude Code runs when an event happens. The events this kit uses:

| Event | When | This kit |
|---|---|---|
| `SessionStart` | a session starts, resumes, or is cleared/compacted | `load-state-on-start.sh`: show the state for this branch, checked against git · `load-lessons.sh`: show your lessons |
| `UserPromptSubmit` | you send a message | `catch-corrections.sh`: your message looks like a correction, so remind the model to record a lesson |
| `PreToolUse` | before a tool runs (matcher picks the tool, e.g. `Bash`) | `block-secrets-and-wipes.sh`: stop `git add` / `git commit -a` of secret files, secret values in a commit or push (with gitleaks), and `rm -rf` of the home folder or disk |
| `Stop` | the model answered without a tool call, so the turn would end | `save-state-before-finish.sh`: code changed but the state file did not, so send Claude back once to update it |

Others exist (`SubagentStop`, `Notification`, `SessionEnd`, ...); see the official hooks docs.

### Hooks that belong to one agent
An agent file can carry its own `hooks:` in the frontmatter; they run only while that agent works. The kit's `qa` agent registers `qa-read-only.sh` for `Write|Edit|MultiEdit|NotebookEdit|Bash`. It allows building, installing, running the app and reading anything, and blocks: writes outside `.agent/qa/`, git commands that change the repository, GitHub writes, in-place editors and formatters, and commands that open windows. That is what makes the QA agent independent in fact, not only in its instructions. It raises the bar rather than being a sandbox: a determined script could still get around it, which is why the agent's instructions say the same thing.

### What a hook receives
JSON on stdin. Common fields: `session_id`, `cwd`, `hook_event_name`, `transcript_path`. Plus per event:
- `PreToolUse`: `tool_name`, `tool_input` (for Bash: `tool_input.command`)
- `UserPromptSubmit`: `prompt`
- `Stop`: `stop_hook_active` (true when Claude is already continuing because a Stop hook blocked earlier)
- `SessionStart`: `source` (`startup`, `resume`, `clear`, `compact`)

### What a hook returns
```
exit 0                       → allow / carry on. stdout JSON may add data:
                               {"hookSpecificOutput": {"hookEventName": "SessionStart",
                                                       "additionalContext": "text for the model"}}
exit 2 + message on stderr   → block. For PreToolUse the tool does not run and the
                               model reads your message and adapts.
exit 0 + {"decision": "block", "reason": "..."}
                             → for Stop: do not end the turn; the reason becomes the
                               model's next instruction.
```
Any other exit code is a non-blocking error: Claude Code shows it and carries on.

### Why `stop_hook_active` matters
If a Stop hook blocks every time, the model can never finish: an endless loop. `save-state-before-finish.sh` lets the stop through when `stop_hook_active` is true and never blocks twice for the same working tree.

## A rule is a request, a hook is a law
A line in `CLAUDE.md` is text the model reads and usually follows. Under a long context, pressure to finish, or a clever-looking shortcut, it can still slip. A hook runs outside the model: `git add .env` is blocked whether the model remembered the rule or not.

Use both: the rule explains *why* (so the model makes good choices in cases the hook does not cover), the hook enforces the few things that must never happen.

## Adding your own
- **Mistake → lesson → check.** A one-off mistake: just fix it. A mistake that could recur: a lesson (the `lesson` skill does it when you correct the agent). Again despite the lesson: a test, a lint rule or a hook. A lesson the whole team needs: one line in the project's `CLAUDE.md` through a PR.
- **A skill** is `~/.claude/skills/<name>/SKILL.md` with `name` and `description` in the frontmatter. The description says what it does and *when to use it*, in the words people actually say. Keep the body to numbered, checkable steps, under about 120 lines.
- **A hook** is a small bash script: read stdin with `jq`, decide, exit. Fail open (`exit 0` when `jq` is missing or the input is odd) unless it guards something that cannot be undone (the secret guard blocks without `jq`), stay fast, and when blocking say what to do instead.
- Test a hook by piping JSON into it before installing, and add the case to `tests/test-hooks.sh`:
  ```bash
  echo '{"cwd":"'"$PWD"'","tool_name":"Bash","tool_input":{"command":"git add .env"}}' | ~/.claude/hooks/block-secrets-and-wipes.sh; echo "exit $?"
  ```
- Team-wide files go in the repo (`CLAUDE.md`, `.claude/`) through a PR; personal ones stay in `~/.claude/` and `CLAUDE.local.md`.
