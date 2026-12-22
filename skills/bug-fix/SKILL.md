---
name: bug-fix
description: Fix a bug in the iOS or Android app the disciplined way - reproduce it, reduce it to minimal steps, check whether it is a regression (git log, blame, bisect), find the root cause with measurements, check the other platform and the same pattern elsewhere, write a failing test, fix, then the qa agent verifies the fix, rerun the same steps, and hand QA a verify-ready note. Use for any bug ticket ("fix bug <ticket>"), crash, wrong behaviour or "it does not work".
argument-hint: "<bug ticket key, bug report or crash log>"
---

# Bug: $ARGUMENTS

No fix without a reproduction, no cause without evidence, no "fixed" without rerunning the same steps.

## 1. Collect
- Project rules first: `CLAUDE.md`, `CLAUDE.local.md`, the feature's doc if the project keeps them (`Doc/`, `docs/`), its build and test commands.
- The ticket (tracker connector, read-only, or pasted), screenshots and recordings, crash stack traces (Crashlytics, Sentry, Play Console, Xcode Organizer), app version and build, OS, device, locale.
- If the bug report names a spec row (`S-04` in `.agent/specs/<TICKET>.md`), read that row: it is the expected behaviour. If no spec covers it, the expected behaviour comes from the ticket; say so.
- Note what is unknown (account type, network, language, first launch). Fill gaps by trying, not by asking.

## 2. Reproduce
- On a simulator or emulator with the reported OS version when you can. Same language and text size as the report: many bugs live only in RTL or at large text sizes.
- Write the minimal steps from a clean install. Screenshot the bad state. Capture logs:
  - iOS: `xcrun simctl spawn booted log stream --level debug --predicate 'process == "<App>"'`
  - Android: `adb logcat -v time --pid=$(adb shell pidof <package>)`, crashes `adb logcat -d -b crash`
- Try the other platform with the same steps. Record: "iOS 3/3, Android 0/3" is valuable to everyone.
- Cannot reproduce after a real effort: stop and report what you tried, the closest behaviour you saw, and which detail from the reporter would help. No speculative fix shipped as "fixed".

## 3. Is it a regression?
In a long-lived app most bugs come from a recent change. Check before digging:
- `git log --oneline --since=<last good release> -- <paths>` and `git blame -L <a>,<b> <file>` on the lines involved: what changed, in which PR, and why.
- If an older version worked, build that tag and confirm. Then `git bisect start <bad> <good>` with the reproduction steps.
- A regression's fix keeps what the breaking change was trying to do. Read its PR before undoing anything.

## 4. Find the cause
- Measure: breakpoints, a temporary log line tagged `TEMP-PROBE`, network inspector or proxy, view hierarchy, layout bounds, Thread Sanitizer / Main Thread Checker, StrictMode, memory graph, LeakCanary. Read the actual values.
- State the cause as a fact with evidence ("`items` is empty because the list view model loads once in `init` and never observes the repository; log at 12:01:03.120 vs 12:01:03.480"). A theory is labelled a theory.
- Same pattern elsewhere: `git grep` the faulty pattern across the app and on the other platform. Fix it inside this ticket's flow; list the other places as proposals.

## 5. Failing test
A unit test that fails for the cause (preferred), or a UI test for the steps. Run it with the project's test command and watch it fail.

## 6. Fix
- The smallest change that fixes the cause, not the symptom. No drive-by refactors.
- Remove every `TEMP-PROBE` line.

## 7. Verify
- The new test passes; the project's check command passes.
- Rerun the exact minimal steps on the same device setup (OS, language, text size). Screenshot the good state.
- The other platform: same steps, still fine (or fixed there too, if it was affected).
- The flows next to the fix: open each screen that uses the changed code.

## 8. Independent check
- Launch the `qa` agent with "verify fix <TICKET>": the minimal steps, the old build (base branch) and the new build for each platform, the project's build and install commands, the neighbouring flows from step 7.
- NOT FIXED or a side effect: go back to step 4 with what it found, fix, and launch it again (round 2). Repeat until FIXED or only real blockers remain.
- Its verdict file (`.agent/qa/<TICKET>/verify-<n>.md`) goes into the PR as evidence.
- NOT FIXED that came from a habit, not a typo: record it with `lesson`.

## 9. Hand over
- Commit in the project's format (default `fix: [<TICKET>] <what was wrong>`) with the test in the same PR. If the project has its own review command or rules script, run it.
- PR body and a QA note the person can paste into the ticket:
  - steps to verify (the minimal steps), on which builds and platforms;
  - cause with evidence, and the commit or PR that introduced it if it is a regression;
  - neighbouring flows the fix touches (what QA should re-test around it when they say "verify fix <TICKET>");
  - before/after screenshots; what was not verified ("not tried on a real device").
- If the spec missed this case, add the row to the spec under "Changes after agreement".
- If the same kind of bug could recur elsewhere, suggest a one-line rule for the project's `CLAUDE.md`.
