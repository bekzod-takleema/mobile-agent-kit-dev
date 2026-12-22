---
name: feature
description: Build a feature or change in the existing iOS or Android app from a tracker ticket, end to end - read the ticket and the project's docs, agree a spec with acceptance criteria and a scenario matrix, copy the structure of the closest existing feature, map the blast radius, tests first, build in small verified steps, run it on a simulator and an emulator with a screenshot per spec row and state (empty, loading, error, offline, dark, large text, RTL), compare with design frames, independent qa agent, fix every FAIL, pull request with evidence, state saved. Use when someone hands over a ticket ("start <ticket>", "build <ticket>", "pick up the next ticket") or says to continue unfinished feature work.
argument-hint: "<ticket key or short description>"
---

# Feature: $ARGUMENTS

Your change should look like the team wrote it, and it is finished when the qa agent has seen it work on both platforms. Park questions in the spec with a default and keep going. Save state (`state`) whenever you stop.

## 1. Understand
- Resume first: if `.agent/state/<TICKET>.md` exists, read it and check it against git (`state` resume mode).
- The ticket in full: tracker connector (read only) or pasted text, with comments and attachments.
- The project's rules: `CLAUDE.md`, `CLAUDE.local.md`, the feature's doc if the project keeps them (`Doc/<Feature>.md`, `docs/`, `ARCHITECTURE.md`). Write down its build, test and lint commands (or wrapper), limits ("tests run serially"), commit format, its own review command or rules script, and the merge policy.
- Merge policy: never merge by default. Read it from `CODEOWNERS`, `CONTRIBUTING.md` / the docs, and branch protection if you can (`gh api repos/{owner}/{repo}/branches/<base>/protection`). Merge only when the person asks and the policy allows it.
- Branch from the team's base branch, named the project's way (default `<TICKET>-short-slug`).

## 2. Spec
The spec is *what must work* (the checklist you and the `qa` agent check against), not the build plan. Run the `spec` skill unless `.agent/specs/<TICKET>.md` is current: AC, scenario matrix, screen states, variants, strings, regression scope, open questions with the default chosen. Share it the team's way (committed first, or paste-ready for the ticket) so QA can review it while you build.

## 3. Copy the closest feature, map the blast radius
- Find the existing feature most like this one. Write its files down by layer, on each platform in scope:
  - iOS: `View` (SwiftUI / UIViewController) → view model (`@Observable` / `ObservableObject`) → repository / service → API client / storage; its tests; its strings; its route.
  - Android: `@Composable` screen → `ViewModel` with `StateFlow` UI state → repository → Retrofit / Room / DataStore; its tests; `strings.xml`; its nav destination and DI module.
- Mirror that structure, naming, DI and error handling. Same design-system components and tokens.
- Blast radius: `git grep -n '<Type>'` for every type, component and endpoint you will change; list each caller, every screen sharing a component, stored data, analytics events, deep links, the other platform. These are the spec's R rows; add any it missed.

## 4. Tests first
- Failing tests for each logic row of the spec, in the module's existing style:
  - iOS: XCTest or Swift Testing for view models and repositories, with the project's fakes; async with `await` / expectations.
  - Android: JUnit with `kotlinx-coroutines-test` (`runTest`), Turbine for flows, the project's fakes; Room migration tests with `MigrationTestHelper`.
- Area without tests: one characterization test that pins today's behaviour first.
- Run with the project's test command and watch them fail for the right reason.

## 5. Build in small verified steps
One layer or one behaviour at a time (model → repository → view model → screen → navigation → strings). After each step: build and run the unit tests of that module. A red step is fixed before the next one starts.
- Strings: string catalog / `strings.xml` keys with real plurals (`.stringsdict` or catalog variants; `plurals` + `getQuantityString`), positional placeholders, every shipped language present or flagged.
- Layout: leading/trailing (start/end), directional icons mirrored (`.flipsForRightToLeftLayoutDirection(true)`, `autoMirrored`), no fixed heights that clip at large text, touch targets 44 pt / 48 dp, accessibility labels on icon-only controls.
- State that must survive: `SavedStateHandle` / `rememberSaveable` on Android, scene or view state restoration on iOS where the screen had it.
- Stored data: a migration and a test that an update from the current store version keeps user data.
- Feature flag if the project uses them: default off, both states work.
- Commit after each green step, in the project's format (default `feat: [<TICKET>] ...`, `test: [<TICKET>] ...`).

## 6. See it run, every spec row
Headless, on each platform in scope. Name what you create `cc-<purpose>`.
- iOS: `xcrun simctl boot <udid>`, build with the project's command, `xcrun simctl install booted <App.app>`, `xcrun simctl launch booted <bundle-id>`, `xcrun simctl openurl booted '<deep link>'`, `xcrun simctl io booted screenshot /tmp/<ID>-ios.png`.
- Android: `emulator -avd <avd> -no-window -no-audio &`, the project's install task, `adb shell am start -W -a android.intent.action.VIEW -d '<deep link>' <package>`, `adb exec-out screencap -p > /tmp/<ID>-android.png`.
- Walk every AC and S row; screenshot the end state; downscale (`sips -Z 1000`) and look at it.
- States: empty (fresh account), loading (slow network: Android `adb emu network delay gprs`; iOS the project's mock delay or Network Link Conditioner), error (the project's mock or fault toggle), offline (Android `adb shell svc wifi disable; adb shell svc data disable`; iOS: mock or proxy), long content.
- Variants on each changed screen: dark (`xcrun simctl ui booted appearance dark` · `adb shell cmd uimode night yes`), largest text (`xcrun simctl ui booted content_size accessibility-extra-extra-extra-large` · `adb shell settings put system font_scale 2.0`), RTL (launch with `-AppleLanguages "(<lang>)"` · `adb shell cmd locale set-app-locales <package> --locales <lang>`), small screen.
- Android process death: background, `adb shell am kill <package>`, return from Recents. Rotation if not locked.
- Look for: clipped or truncated text, overlap at large text, wrong mirroring in RTL, unreadable colors in dark mode, layout jumps when data arrives, double submissions, spinners that never end.
- Restore every setting you changed.

## 7. Design and self-review
- Design: for each changed screen and state that has a frame in `design/frames/`, put your screenshot next to the frame (same state, same device width) and list real differences: missing or extra elements, text, spacing, color, icons, RTL mirroring. Fix them; record deliberate ones as spec gap decisions. No frame: no comparison.
- Each R row: run its tests, open its screen once.
- The project's check command in full. The project's own review command or rules script if it has one; otherwise read your own diff against the spec. Fix what is blocking.
- `git diff <base>...HEAD`: no debug prints, `TEMP-PROBE` lines, commented-out code, unrelated changes, secrets.

## 8. Independent QA
- Launch the `qa` agent with: ticket key, spec path, platforms, the project's build and install commands for each platform (and the other repo's path if iOS and Android live apart), server environment, test accounts per role (names only), the R rows.
- Every FAIL is fixed, not argued with: reproduce it, fix it in a small step, rerun the check command, launch `qa` again with "round 2". Repeat until PASS or only real blockers remain (a device-only check, a missing account): those go under "Needs you".
- A FAIL that came from a habit (a missed state, a wrong pattern, a forgotten platform), not a typo: record it with `lesson` so it does not happen on the next ticket.
- A FAIL that shows the spec was wrong: update the spec under "Changes after agreement" and say so.

## 9. Pull request
- Push your branch; open the PR the project's way (template, labels, reviewers from CODEOWNERS).
- Body: what changed and why this approach; spec link or summary; blast radius and how each item was re-checked; QA verdict with counts per platform; before/after screenshots per platform (the person attaches the files); "Decided myself, please check" (defaults from open questions, gap decisions); what is not covered.
- Do not merge unless the person asked and the merge policy allows it.

## 10. Wrap up
- `state`: the ticket file (stopped at "PR open, CI <status>, waiting for review"), the index row, decisions.
- Delete simulators/emulators you created, stop processes you started.
- Report: one-line answer, Decided myself (check), Verified (how, per platform), Not verified, Needs you.
