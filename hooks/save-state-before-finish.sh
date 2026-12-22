#!/bin/bash
# Stop: if this session changed source files but no state file changed
# (.agent/STATE.md or .agent/state/*.md), block the stop once and ask for a
# state update. Never loops: when
# Claude is already continuing because of a Stop hook (stop_hook_active=true)
# it lets the stop through, and it never blocks twice for the same tree.
# Only runs in projects that have an .agent/ folder. Fails open.
set -u
command -v jq >/dev/null 2>&1 || exit 0

input="$(cat)"
[ "$(printf '%s' "$input" | jq -r '.stop_hook_active // false' 2>/dev/null)" = "true" ] && exit 0
sid="$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)"
cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
[ -n "$sid" ] || exit 0
[ -n "$cwd" ] || cwd="${CLAUDE_PROJECT_DIR:-$PWD}"

root="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)" || exit 0
[ -d "$root/.agent" ] || exit 0

dir="${TMPDIR:-/tmp}/claude-kit"
base="$dir/$sid.start"
[ -f "$base" ] || exit 0
read -r start_fp start_state start_root < "$base" || exit 0
[ "$start_root" = "$root" ] || exit 0

fingerprint() {
  {
    git -C "$1" rev-parse HEAD 2>/dev/null
    git -C "$1" status --porcelain=v1 --untracked-files=all -- . ':(exclude).agent' ':(exclude)CLAUDE.md' ':(exclude)CLAUDE.local.md' 2>/dev/null
    git -C "$1" diff HEAD -- . ':(exclude).agent' ':(exclude)CLAUDE.md' ':(exclude)CLAUDE.local.md' 2>/dev/null
    (cd "$1" 2>/dev/null && git ls-files -o --exclude-standard -- . ':(exclude).agent' ':(exclude)CLAUDE.md' ':(exclude)CLAUDE.local.md' | git hash-object --stdin-paths) 2>/dev/null
  } | shasum | cut -c1-40
}
state_sum() {
  {
    [ -f "$1/.agent/STATE.md" ] && cat "$1/.agent/STATE.md"
    for f in "$1"/.agent/state/*.md; do [ -f "$f" ] && { echo "$f"; cat "$f"; }; done
  } 2>/dev/null | shasum | cut -c1-40
}

now_fp="$(fingerprint "$root")"
[ "$now_fp" = "$start_fp" ] && exit 0

now_state="$(state_sum "$root")"
[ "$now_state" != "$start_state" ] && exit 0

marker="$dir/$sid.blocked"
[ -f "$marker" ] && grep -qx "$now_fp" "$marker" 2>/dev/null && exit 0
printf '%s\n' "$now_fp" >> "$marker" 2>/dev/null

jq -cn --arg r "Source files changed in this session, but no state file did. Before you finish, run the state skill: rewrite .agent/state/<TICKET>.md for this branch (where it stopped, next step, done vs not verified, open questions, with the current commit) and its row in .agent/STATE.md. If nothing worth saving happened, say so in one line and stop." \
  '{decision: "block", reason: $r}'
exit 0
