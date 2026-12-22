---
name: lesson
description: Turn a correction into a lesson the agent follows from then on - one line in .agent/LESSONS.md (this project) or ~/.claude/LESSONS.md (this person, every project), loaded automatically at the start of every session. Use when the person corrects you ("no, that's wrong", "I told you", "не так", "غلط"), says "remember this", "always / never do X", "from now on", when a QA FAIL, a review finding or a failed check shows a mistake that could happen again, and when someone asks to see, change or delete their lessons.
argument-hint: "<what went wrong, or 'show my lessons'>"
---

# Lesson: $ARGUMENTS

Every correction is a chance to make the agent better for this person. A lesson recorded today means the same mistake is unlikely tomorrow; after a month the difference is large. Lessons are personal: each person teaches their own agent.

## 1. Is it a lesson?
Yes, when the mistake could happen again in later work:
- the person corrected what you did or how you did it, and explained (or it is clear) why;
- a QA FAIL, a review finding or a failed build or test that came from a habit, not a typo;
- the person says "remember", "always", "never", "from now on".

No: a one-off choice for this task ("make this button red"), a typo, something the project's own `CLAUDE.md` already says (then you broke an existing rule: follow it, no new line). Not a lesson: say nothing about lessons.

## 2. Where it goes
| Lesson is about | File |
|---|---|
| This app or repo: its code, screens, commands, team habits, its QA quirks | `.agent/LESSONS.md` in the repo (personal, never committed) |
| How this person likes to work, in every project | `~/.claude/LESSONS.md` |

Create the file from `~/.claude/templates/LESSONS.md` if it does not exist.

## 3. Write one line
`- <Rule, imperative, specific>. Check: <how to see it was followed>. — <what went wrong>, <yyyy-mm-dd>`

- Specific beats general. Not "be careful with lists", but "Every list screen gets an empty state. Check: the screen with 0 items shows the placeholder, not a blank view."
- Name the real thing: the screen, type, command, file, setting.
- In English, whatever language the correction was in, so every model reads it the same way.

## 4. Already there? Sharpen it
Search the file first (`grep -in '<keyword>'`). The same mistake again means the line was not clear enough:
- rewrite it sharper (a concrete trigger, a concrete check) and add `×2`, `×3` to the end;
- at `×3`, propose to the person a check that does not depend on memory: a unit test, a lint rule, a line in the project's check script or a hook. Show the change; add it only with their OK.

Two lines that say the same thing: merge them. Keep each file under about 60 lines; when it grows, merge related lines.

## 5. Tell the person
One short line in their language, e.g. "Записал урок: пустое состояние на каждом экране со списком." Then carry on with the task.

## Show, change, delete
"Show my lessons": print both files. "Forget the lesson about X": delete that line and confirm. "That lesson is wrong": fix it the way the person explains.
