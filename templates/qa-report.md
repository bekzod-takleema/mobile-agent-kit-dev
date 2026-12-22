# QA <TICKET>, round <n>: PASS | FAIL

**Spec:** `.agent/specs/<TICKET>.md` (status: <draft / agreed>) · **Date:** <YYYY-MM-DD>
**Counts:** iOS <pass>/<total> · Android <pass>/<total> · FAIL <n> · NOT RUN <n>

## Builds and devices
| Platform | Build (configuration, version, build number, commit) | Devices (model, OS, how started) |
|---|---|---|
| iOS | <Release, 4.12 (1870), abc1234> | <iPhone 17 Pro iOS 27 sim `cc-qa-ios`, headless> |
| Android | <release, 4.12 (41200), abc1234> | <Pixel 9 API 36 emu, `-read-only -no-window`> |
Server: <staging / dev>. Accounts: <role: account name, never passwords>.

## Failures
Every FAIL has numbered steps from a fresh install or a named starting state, expected vs actual, and evidence.
| ID | Platform | Expected | Actual | Steps | Evidence |
|---|---|---|---|---|---|
| <S-04> | <Android> | <…> | <…> | 1. … 2. … 3. … (repro 3/3) | `shots/S-04-android.png`, `logs/S-04-android.txt` |

## All rows
| ID | Check | iOS | Android | Evidence |
|---|---|---|---|---|
| AC-1 | <…> | PASS | PASS | `shots/AC-1-ios.png`, `shots/AC-1-android.png` |
| S-01 | <…> | PASS | FAIL | … |
| ST-<screen>-empty | empty state | PASS | PASS | … |
| V-<screen>-rtl | RTL layout | PASS | PASS | … |
| V-<screen>-ax | largest text | PASS | PASS | … |
| D-<screen>-<state> | vs `design/frames/<frame>.png` | PASS | NOTE | `shots/D-<screen>-android.png` |
| R-01 | regression: <flow> | PASS | PASS | … |
| R-tests | automated tests of touched modules: `<command>` | PASS (n) | PASS (n) | `logs/tests-*.txt` |
| R-upgrade | update over the base branch build keeps data | PASS | PASS | … |
Results: PASS · FAIL · NOTE (works, but differs from the design or has a minor issue, listed below) · NOT RUN (reason below) · n/a (the spec says this platform is not in scope).

## Design comparison
| Frame | Platform | Element | Frame | Running app | Severity |
|---|---|---|---|---|---|
| `<frame>.png` | <iOS> | <title spacing> | <16 pt> | <24 pt> | <minor> |
Expected deviations (spec gap decisions G-n) are listed here and not counted as failures.

## Accessibility audit
| Screen | Platform | Finding | Element | Evidence |
|---|---|---|---|---|

## Not run
- <ID, platform>: <why: no device, needs a real device for push/camera/purchases, missing account> → <what would run it>

## Pre-existing failures
- <test that also fails on the base branch, with evidence>; not caused by this change.

## Rounds
- Round 1 (<date>, <commit>): <n> FAIL: <IDs>.
- Round 2 (<date>, <commit>): re-ran FAIL rows + regression; earlier PASS rows carried.

## Cleanup
Simulators/emulators deleted: <names> · worktrees and derived data removed: yes · device settings restored (text size, appearance, language, network): yes · test data left on <server>: <list or "none">
