# INSTALL: instructions for Claude

**Claude, the person asked you to set them up with this kit. Follow these steps in order.** They are safe to run again: unchanged files are skipped, and nothing is overwritten without a backup. Do not commit, push, publish or send anything. Show the person a short summary at the end.

`KIT` below is the folder this file is in. `TS` is one timestamp for the whole run: `TS=$(date +%Y%m%d-%H%M%S)`.

Everything lands flat under `~/.claude/`:

| From the kit | To `~/.claude/` |
|---|---|
| `CLAUDE.md` | `CLAUDE.md` (merged, see A3) |
| `hooks/*.sh` | `hooks/` |
| `skills/*` (feature, bug-fix, spec, state, lesson, setup-machine) | `skills/` |
| `agents/qa.md` | `agents/` |
| `templates/*` | `templates/` |

Build the list once as `src<TAB>dest` pairs and use it in A2 and A3:
```bash
pairs() {
  ( cd "KIT" && find hooks skills agents templates -type f ! -name .DS_Store ) | while read -r p; do
    printf '%s\t%s\n' "$p" "$p"
  done
}
```

## Part A: global setup (once per machine)

### A1. Check the machine
```bash
uname -s; bash --version | head -1; git --version; jq --version
for t in xcodebuild xcrun adb emulator node agent-device gitleaks gh; do printf '%-13s %s\n' "$t" "$(command -v $t || echo missing)"; done
```
- `jq` missing: stop and tell the person how to install it (`brew install jq`). Without it the hooks do nothing and the qa agent refuses to run.
- Missing mobile tools are fine here: the `setup-machine` skill installs them later (Node, the `agent-device` driver, a simulator, an emulator). `gitleaks` is recommended: with it the secret guard also scans what a commit or push contains (`brew install gitleaks`).

### A2. Back up what you will replace
Only kit files that already exist and differ from the kit are copied (`settings.json` and `CLAUDE.md` get their own `.bak-$TS` in A3 and A4, only when changed):
```bash
B="$HOME/.claude/backups/mobile-kit-$TS"; mkdir -p "$B"
pairs | while IFS=$'\t' read -r p d; do
  [ -e "$HOME/.claude/$d" ] && ! cmp -s "KIT/$p" "$HOME/.claude/$d" && mkdir -p "$B/$(dirname "$d")" && cp "$HOME/.claude/$d" "$B/$d"
done
find "$B" -type f | head -40
```
If nothing was copied, remove the empty backup folder (`rmdir "$B"`): nothing will be replaced.

### A3. Copy the kit files
For each pair from `pairs` (source `KIT/<src>`, destination `~/.claude/<dest>`; keep the executable bit on `hooks/*.sh` and `skills/*/scripts/*.sh`):
- destination missing → copy it;
- destination identical (`cmp -s`) → skip;
- destination different → keep the old one as `<file>.bak-$TS` next to it, then copy. Mention it in the summary: the person may have customised it.
- A personal skill or agent with the same name but clearly different purpose (for example their own `qa` agent): do not replace it. Skip, and list the clash in the summary.

`~/.claude/CLAUDE.md`:
- missing → copy `KIT/CLAUDE.md`;
- present → do **not** replace it. Compare the two. Append only the kit sections whose topics the person's file does not already cover, under a heading `## From the mobile kit` (copy the file to `CLAUDE.md.bak-$TS` first; nothing to append, nothing to copy). Never delete or reword their lines. If their file contradicts the kit, keep theirs and list the conflict in the summary.

### A4. Merge the hooks into `~/.claude/settings.json`
Existing keys (model, permissions, env, other hooks) must survive. Kit hooks are added only if a hook with the same command is not already there. (`qa-read-only.sh` is not registered here: the `qa` agent loads it from its own frontmatter.)
```bash
S="$HOME/.claude/settings.json"; [ -f "$S" ] || echo '{}' > "$S"
jq -e . "$S" >/dev/null || { echo "settings.json is not valid JSON: stop and show it to the person"; exit 1; }
jq -s '.[0] as $cur | .[1].hooks as $kit
  | $cur | .hooks = (reduce ($kit | to_entries[]) as $e (($cur.hooks // {});
      .[$e.key] = ((.[$e.key] // []) as $have
        | $have + [ $e.value[] | select(([.hooks[].command] - [$have[].hooks[]?.command]) | length > 0) ])))' \
  "$S" "KIT/settings.claude.json" > "$S.new-$TS" \
&& jq -e . "$S.new-$TS" >/dev/null \
&& { cmp -s "$S" "$S.new-$TS" && rm "$S.new-$TS" || { cp "$S" "$S.bak-$TS"; mv "$S.new-$TS" "$S"; }; }
jq '.hooks | map_values(length)' "$S"
```
If the person already has their own `PreToolUse` Bash guard or `Stop` hook, both run. That is fine; mention it.

### A5. Make the hooks executable and verify
```bash
chmod +x ~/.claude/hooks/*.sh ~/.claude/skills/*/scripts/*.sh 2>/dev/null
bash "KIT/tests/test-hooks.sh" "$HOME/.claude/hooks"
```
Every line must say PASS. If something fails, show the failing lines, fix the cause (usually a missing `jq` or a non-executable file) and rerun. Do not continue with a failing hook. Then tell the person to restart Claude Code (hooks, skills and agents are read at session start) and to say "prepare my machine" once: the `setup-machine` skill adds what the `qa` agent needs.

## Part B: project setup (once per app repo)

Run this when the person opens Claude Code in their app's repo and asks to set it up. `ROOT=$(git rev-parse --show-toplevel)`.
`~/.claude/templates/STATE.md` and `~/.claude/templates/DECISIONS.md` start with a one-line `<!-- ... -->` note saying what they become; drop that line when you write them into the repo.

### B1. Look at what the team already has
The team's setup always wins. Find it before writing anything:
```bash
cd "$ROOT"
git ls-files --error-unmatch CLAUDE.md .claude/CLAUDE.md 2>/dev/null
ls .claude/commands .claude/skills .claude/agents 2>/dev/null
ls -d Doc docs ARCHITECTURE.md CONTRIBUTING.md .github/CODEOWNERS CODEOWNERS .github/workflows Scripts scripts fastlane design 2>/dev/null
wc -l CLAUDE.md .claude/CLAUDE.md CLAUDE.local.md 2>/dev/null
```
Note: project commands and skills by name (and any that share a name or purpose with a kit skill: review, QA, spec, ticket), feature docs, CI rule scripts, review bots, CODEOWNERS (who merges), commit format, the build wrapper. **Never edit or overwrite** a tracked `CLAUDE.md`, anything in `.claude/commands`, `.claude/skills`, `.claude/agents`, CI files or rule scripts.

### B2. Detect the platform
- **iOS**: `*.xcworkspace`, `*.xcodeproj`, `Package.swift`, `Project.swift` (Tuist) or `project.yml` (XcodeGen).
- **Android**: `settings.gradle` or `settings.gradle.kts` with an application module.
- iOS and Android in separate repos: run Part B in each.

### B3. CLAUDE.md
- The repo has one: leave it as it is. Never edit the team's file.
- The repo has none: tell the person to run Claude Code's built-in `/init` (it reads the project and writes `CLAUDE.md`). Do not write one yourself.

### B4. Working files
- `.agent/STATE.md` (the index of work in progress) and `.agent/DECISIONS.md` missing → copy from `~/.claude/templates/`, fill the date; if the current branch carries a ticket key, add its row from `git status` and `git log -5`.
- Create `.agent/state/` (one file per ticket, written by the `state` skill), `.agent/specs/` and `.agent/qa/`.
- `.agent/LESSONS.md` is created by the `lesson` skill the first time the person corrects the agent; nothing to do now.
- `.agent/` is personal by default: `grep -qx '.agent/' .git/info/exclude || echo '.agent/' >> .git/info/exclude`. It never shows up in a PR. If the team decides to share specs in the repo, the exclude line becomes `.agent/*` followed by `!.agent/specs/` (their call, their edit); state and QA files stay personal.
- `design/frames/`: do not create or fill it. Tell the person the naming convention (`<screen>--<state>[--<variant>][--ios|--android].png`) and that exported frames let the qa agent compare screens with the design.

### B5. Smoke test in the project
```bash
cd "$ROOT"
printf '{"session_id":"install-check","cwd":"%s","hook_event_name":"SessionStart","source":"startup"}' "$ROOT" | ~/.claude/hooks/load-state-on-start.sh | jq -r '.hookSpecificOutput.additionalContext' | head -5
printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"git add .env"}}' "$ROOT" | ~/.claude/hooks/block-secrets-and-wipes.sh; echo "secrets exit $? (expect 2)"
printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"git push origin main"}}' "$ROOT" | ~/.claude/hooks/block-secrets-and-wipes.sh; echo "push exit $? (expect 0: pushing is left to GitHub)"
printf '{"cwd":"%s","tool_name":"Edit","tool_input":{"file_path":"%s/README.md"}}' "$ROOT" "$ROOT" | ~/.claude/hooks/qa-read-only.sh; echo "qa-read-only exit $? (expect 2)"
rm -f "${TMPDIR:-/tmp}/claude-kit/install-check."*
git status --short   # must show nothing new from the kit (.agent/ is excluded)
```

## Part C: summary
Print about 12 lines:
- installed / updated / skipped files, every `.bak-$TS`, and name clashes left alone;
- hooks merged into settings and the PASS count from A5;
- project: platform, what the team already has (commands, docs, review steps, who merges), files written (`.agent/`), TODOs left;
- conflicts with their existing setup;
- next step: "restart Claude Code, say 'prepare my machine' once, then try: 'Start <KEY>-<n>'";
- one line: "When the agent gets something wrong, tell it what and why. It records a lesson and loads it in every session after.".
