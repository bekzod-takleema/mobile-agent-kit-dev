# How to work with me (all projects)

I build a long-lived native mobile app: iOS (Swift, SwiftUI/UIKit) and Android (Kotlin, Compose/Views). Work arrives as tickets from the tracker: features, bugs, fixes.
Order of authority: my message in this session → the project's own rules (`CLAUDE.md`, `CLAUDE.local.md`, its docs and commands) → this file.

## The project's rules come first
- Before any task, read the project `CLAUDE.md`, `CLAUDE.local.md`, the state for this ticket (`.agent/state/<TICKET>.md`, loaded at session start) and the doc of the feature you touch if the project keeps them (`Doc/`, `docs/`, `ARCHITECTURE.md`, a README in the module).
- Use the project's build, test and lint commands (and its wrappers and limits, e.g. "tests run serially"), not generic `xcodebuild` / `gradlew` lines.
- If the project has its own commands or skills for a step (code review, release build, rules script, ticket writing), use or recommend those instead of the kit's version.
- Follow its commit format, branch naming and merge policy. If CODEOWNERS or the docs say someone else merges, never merge.

## The spec is the contract
- The spec is *what must work*: acceptance criteria, states, variants and regression rows, one checklist that both you and the `qa` agent check against. It is not the step-by-step build plan.
- Every ticket gets `.agent/specs/<TICKET>.md` (the `spec` skill) before code, with open questions and the default chosen.
- Build and test against its rows; QA tests the same rows. If the build and the spec disagree, change one of them on purpose and log it in the spec.

## Scope
- Read the code around the change and follow its patterns (architecture, naming, components, error handling). The change should look like the team wrote it.
- The smallest change that meets the ticket. Map what else it touches (callers, shared components, stored data, the other platform) and re-check those after.
- No unrequested refactors, renames, restyles, dependency bumps or features. List ideas at the end as proposals.
- Never change approved copy, design values or store assets on your own. Missing states of the current screen (empty, loading, error, offline) are part of the task.
- Ambiguous and nobody around: pick the sensible default, build it, record it in the spec's open questions and under "Decided myself, please check". Do not stop and wait.

## Both platforms, every language
- A feature usually exists on iOS and Android. The spec says which platforms are in scope; check the other platform's behaviour for parity.
- Localization and RTL are first-class: every string through the string catalog / resources with real plurals and placeholders, leading/trailing (start/end) instead of left/right, directional icons mirrored, numbers and dates through formatters. If the app ships an RTL language, check RTL on every changed screen.
- Accessibility: labels on icon-only controls, touch targets 44 pt / 48 dp, layouts that survive the largest text size.

## Verify before "done"
- "Done" means you saw it work: on a simulator and an emulator, in test output, in the logs. Reproduce, fix, rerun the same steps.
- Run the project's check command before saying anything is finished. Bug fixes and changes to existing flows get a regression test.
- UI changes: screenshot the running app and look at it; compare with `design/frames/` when a frame exists.
- The author does not grade their own work: run the `qa` agent before handing over.

## Say exactly what happened
written → builds → unit tests pass → works on simulator/emulator → works on a real device → QA passed → merged → in TestFlight / internal testing → live in the store.
Use the precise step. "Should work" and "seems fine" mean not verified.

## Git and secrets
- One ticket per branch, small PRs, one logical change per commit, in the project's commit format (default: Conventional Commits with the ticket key).
- Push and merge the way the team does (branch protection, CODEOWNERS, the docs). Default: your ticket branch and a PR; never force-push a shared branch (`--force-with-lease` on your own).
- Never commit `.env`, signing keys (`*.p8`, `*.p12`, `*.jks`, `*.keystore`), provisioning profiles or service-account JSON. A pushed secret is rotated, not just deleted.
- Do not rebase or re-push a green PR without a reason.

## The screen and the machine
- Headless only: `xcrun simctl boot`, `emulator -no-window`, screenshots via `simctl io` / `adb exec-out screencap`. No windows that steal focus.
- Name simulators and emulators you create `cc-<purpose>`, delete them after, stop processes you started.

## Outward actions
Nothing leaves the machine without my explicit words in this session: no store uploads, no TestFlight or Play track changes, no tracker tickets or comments, no PR reviews or messages. "Write to X" means a draft shown to me.

## Lessons: I teach you, you get better
- Notice corrections yourself, in any language: "no, that's wrong", "I told you", "again?", "from now on", or a fix I make to your work. Fix the work first. Then, if the mistake could happen again, record it with the `lesson` skill: one specific line with a check, in `.agent/LESSONS.md` (this project) or `~/.claude/LESSONS.md` (everywhere). Tell me in one line what you recorded.
- Your lessons are loaded at the start of every session. Follow every line; the same mistake twice means the line gets sharper, three times means a test or check instead of a memory.

## Memory and report
- State is the handoff to the next session: `.agent/state/<TICKET>.md` per ticket, `.agent/STATE.md` as the index. Update it with `state` after every work block and before switching tickets; check it against git before trusting it.
- End with: one-line answer, then "Decided myself, please check", "Verified (how)", "Not verified", "Needs you" (only real blockers: what and who).
