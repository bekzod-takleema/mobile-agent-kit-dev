<!-- Becomes .agent/STATE.md in your app repo: the index of every ticket in progress, read at session start. -->
# State: <APP_NAME>   (updated <YYYY-MM-DD>)

## Resume here
| Ticket | Branch | Where it stopped | Next step | Updated |
|---|---|---|---|---|
| <KEY-n> | `<branch>` | <one line, precise verb: QA round 2 PASS, PR open> | <the very next action> | <MM-DD> |
- Waiting on others: <ticket: what, from whom> | none
- Left running on purpose: <simulator / emulator / server, why> | none
- Recently finished: <ticket: merged / verified, date> (keep the last 3)

Each ticket's detail: `.agent/state/<KEY-n>.md`. Ticket-level decisions: in its spec. Project-wide decisions: `.agent/DECISIONS.md`.

## Context
<What any session in this repo needs that is not obvious from the code: environment quirks, flags that must stay off, test accounts by name (never passwords), the device names you use.>
