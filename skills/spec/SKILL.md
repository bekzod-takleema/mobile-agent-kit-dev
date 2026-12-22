---
name: spec
description: Turn a tracker ticket into .agent/specs/<TICKET>.md, the one file developers and QA both work from - acceptance criteria, a scenario matrix (roles, data states, offline, lifecycle, deep links), screen states, variants (iOS and Android, minimum OS, small screen, largest text, dark mode, RTL), strings, design gaps, data compatibility, regression scope, test mapping, out of scope, and open questions with the default chosen. Use when someone starts a ticket, says "write the spec for <ticket>", "what exactly are we building", or when QA wants to agree on what will be tested.
argument-hint: "<ticket key, ticket text or link>"
---

# Spec: $ARGUMENTS

The spec is *what must work*: acceptance criteria, states, variants and regression rows in `.agent/specs/<TICKET>.md`, written before code, one checklist that both the developer and the `qa` agent check against. It is not the step-by-step build plan. The developer builds and writes tests against its rows; the `qa` agent and the QA engineer test the same rows; bugs point to a row. Write it so that both sides can say "yes, that is what we mean" before any code exists.

## 1. Get the ticket
- Tracker connector available (Linear, Jira): read the ticket with comments and attachments. Read only; never change the ticket.
- Otherwise ask the person to paste it. Keep the ticket text in the conversation; the spec references it, does not copy it.
- Key: the ticket key as the tracker writes it. For work without a ticket: `LOCAL-<yyyymmdd>-<slug>`.
- If `.agent/specs/<TICKET>.md` already exists, update it: keep row IDs stable, add changes to "Changes after agreement".

## 2. Read what already exists
This is a long-lived app; the spec starts from today's behaviour, not from a blank page.
- The project's own rules first: `CLAUDE.md`, `CLAUDE.local.md`, and the feature's doc if the project keeps them (`Doc/<Feature>.md`, `docs/`, `ARCHITECTURE.md`). If the project has its own spec or ticket format, fill that instead and keep the kit's sections only where they add something.
- The code of the area on both platforms: screens, view models, repositories, endpoints, stored data, strings, analytics events, existing tests.
- `design/frames/` for this feature (file names follow `<screen>--<state>[--<variant>].png`). Downscale before looking: `sips -Z 1000 <file> --out /tmp/<name>.png`.
- Earlier specs that touch the same screens: `ls .agent/specs/`, `grep -l "<ScreenName>" .agent/specs/*.md`.

## 3. Write the file
Copy `~/.claude/templates/spec.md` to `.agent/specs/<TICKET>.md` and fill every section. Remove example rows; never leave a placeholder.

**Today.** What the area does now and what existing users rely on. Read it from the code and, if cheap, the running app.

**Acceptance criteria** (`AC-n`). Given / When / Then, each one observable by a tester on a device. "Works correctly", "is fast", "looks good" are not criteria. Copy only from the ticket or the design; anything new is *(proposed)*.

**Scenario matrix** (`S-nn`). Walk each axis and keep the rows that matter for this ticket:
- roles and account states: signed out, new user, returning user with data, free / paid, admin, the role that must NOT be allowed (the server refuses; hiding a button is not enough);
- data: none, one, many (pagination end), very long names, items that changed or were deleted on the server since they were cached;
- network: offline, slow, failure mid-request, retry;
- lifecycle: background and return, process killed mid-flow (Android process death, iOS relaunch), rotation if not locked;
- entry points: deep link, push notification, back / swipe-back, coming back from another tab;
- what-if: double tap on the primary action, two devices on one account, session expired mid-flow.
Mark per row whether it applies to iOS, Android or both. If the platforms behave differently on purpose, say how.

**Screen states** (`ST`). Per changed screen: loading (only when nothing is cached), empty, error with retry, offline, long content. "n/a" needs a reason.

**Variants** (`V`). Minimum and latest OS per platform, small screen, largest text, dark mode, RTL (if the app ships an RTL language), tablet / rotation. Name the concrete simulator and emulator.

**Strings.** Every new or changed user-facing string: key, default text, languages that need it, plural forms (Arabic and several other languages have more than two), placeholders, no concatenation.

**Design.** Frames used; states with no frame; each design-vs-logic gap with the decision and who confirms (`G-n`). Never describe a frame you have not opened.

**Data and compatibility.** Stored data and migration (an update must not lose what users have), API changes and old app versions, analytics events, feature flag with its default.

**Regression scope** (`R-nn`). Existing flows that share code, data, components or endpoints with the change: `git grep` the types and components you will touch and name each flow. These are the rows QA re-tests around the change.

**Test mapping.** Every AC and every logic row (permissions, data, money) maps to an automated test (unit / UI) with the planned file; visual rows map to QA screenshots.

**Out of scope** and **Open questions**: each question with the default you will build and who decides. A question never blocks building.

## 4. Sanity pass
- Every AC is covered by at least one S row, and every S row has an expected result a tester can see.
- Both platforms appear in every row, or the row says why not.
- RTL, largest text and offline appear somewhere, or the spec says why they do not apply.
- No invented copy, prices, limits or business rules: those come from the ticket, the design or an open question.
- Under about 150 lines. Tables over prose.

## 5. Agree it with QA
- Tell the person: path, number of AC / S / R rows, open questions with defaults.
- The spec is shared in one of two ways, whichever the team uses: the team commits `.agent/specs/` with the branch, or `.agent/` stays personal and the person pastes the spec into the ticket or the PR description. Offer the paste-ready text; never post it yourself.
- When a QA engineer has reviewed it, set "Spec status: agreed with QA (<name>, <date>)". Any later change goes under "Changes after agreement" with the date, so QA sees what moved.
