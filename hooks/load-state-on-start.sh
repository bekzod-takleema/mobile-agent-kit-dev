#!/bin/bash
# SessionStart: tell the model where work stopped, for the branch it is on.
#   1. Finds the state file for the current work item: .agent/state/<TICKET>.md,
#      matched by its "branch:" line or by the ticket key in the branch name.
#   2. Checks it against git: commits made since it was written, a rebase or
#      branch switch, uncommitted changes, age in days. Warns when it is stale.
#   3. Adds the top of .agent/STATE.md (the index of all work in progress).
# Also records a fingerprint of the working tree so save-state-before-finish.sh can tell
# whether this session changed source files. Fails open: any problem, exit 0.
set -u
command -v jq >/dev/null 2>&1 || exit 0

input="$(cat)"
sid="$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)"
cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
[ -n "$cwd" ] || cwd="${CLAUDE_PROJECT_DIR:-$PWD}"

root="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)" || exit 0
[ -n "$root" ] || exit 0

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

if [ -n "$sid" ]; then
  dir="${TMPDIR:-/tmp}/claude-kit"
  mkdir -p "$dir" 2>/dev/null
  base="$dir/$sid.start"
  [ -f "$base" ] || printf '%s %s %s\n' "$(fingerprint "$root")" "$(state_sum "$root")" "$root" > "$base" 2>/dev/null
fi

[ -d "$root/.agent" ] || exit 0

branch="$(git -C "$root" symbolic-ref --short -q HEAD 2>/dev/null)"
key="$(printf '%s' "$branch" | grep -oiE '[a-z][a-z0-9]*-[0-9]+' | head -n 1 | tr '[:lower:]' '[:upper:]')"

file=""
if [ -n "$branch" ] && [ -d "$root/.agent/state" ]; then
  file="$(grep -lE "branch: \`?${branch}\`?( |$|·)" "$root"/.agent/state/*.md 2>/dev/null | head -n 1)"
fi
[ -z "$file" ] && [ -n "$key" ] && [ -f "$root/.agent/state/$key.md" ] && file="$root/.agent/state/$key.md"

warn=""
addw() { warn="${warn}- $1
"; }

ctx=""
if [ -n "$file" ]; then
  rel="${file#$root/}"
  ctx="Current branch: ${branch:-detached HEAD}. State for this work item ($rel, first 20 lines):

$(head -n 20 "$file")
"
  sha="$(sed -n 's/.*commit: `\{0,1\}\([0-9a-f]\{7,40\}\).*/\1/p' "$file" | head -n 1)"
  if [ -n "$sha" ]; then
    if ! git -C "$root" cat-file -e "$sha^{commit}" 2>/dev/null; then
      addw "The state names commit $sha, which this clone does not have. Fetch, or check the branch."
    elif git -C "$root" merge-base --is-ancestor "$sha" HEAD 2>/dev/null; then
      n="$(git -C "$root" rev-list --count "$sha..HEAD" 2>/dev/null)"
      if [ "${n:-0}" -gt 0 ]; then
        addw "$n commit(s) since this state was written; it may be out of date:
$(git -C "$root" log --oneline -5 "$sha..HEAD" 2>/dev/null | sed 's/^/    /')"
      fi
    else
      addw "HEAD is not a descendant of the state's commit $sha (rebased, reset or a different branch). Re-check before trusting it."
    fi
  fi
  now="$(date +%s)"
  mtime="$(stat -c %Y "$file" 2>/dev/null || stat -f %m "$file" 2>/dev/null)"
  if [ -n "$mtime" ]; then
    days=$(( (now - mtime) / 86400 ))
    [ "$days" -ge 3 ] && addw "Written $days days ago. Check the PR, CI and the tracker before continuing."
  fi
elif [ -n "$branch" ] && [ -d "$root/.agent/state" ]; then
  ctx="Current branch: $branch. No state file matches it in .agent/state/${key:+ (looked for $key.md)}.
"
fi

dirty="$(git -C "$root" status --porcelain=v1 -- . ':(exclude).agent' ':(exclude)CLAUDE.local.md' 2>/dev/null | wc -l | tr -d ' ')"
[ "${dirty:-0}" -gt 0 ] && addw "$dirty uncommitted change(s) in the working tree (not including .agent/)."

if [ -f "$root/.agent/STATE.md" ]; then
  n=20; [ -n "$file" ] && n=14
  ctx="${ctx}
Index of work in progress (.agent/STATE.md, first $n lines):

$(head -n "$n" "$root/.agent/STATE.md")
"
fi

[ -n "$warn" ] && ctx="${ctx}
Check before resuming:
${warn}"

[ -n "$ctx" ] || exit 0
ctx="${ctx}
Read the full files if you need more. Verify against git before stating where things stand."

jq -cn --arg c "$ctx" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}'
exit 0
