# <TICKET>: <title>

**Ticket:** <link or "pasted, see Source"> · **Platforms:** iOS + Android | iOS only | Android only · **Branch:** `<TICKET>-<slug>`
**Design frames:** `design/frames/<screen>--<state>.png`, … | none · **Spec status:** draft | agreed with QA (<name>, <YYYY-MM-DD>)

## Goal
<One or two sentences from the user's point of view: who gets what, and why.>

## Today
<How the area works right now, read from the code and the running app. What existing users rely on that must not change.>

## Acceptance criteria
- **AC-1**: Given <state>, when <action>, then <result the user can see>.
- **AC-2**: …
Copy comes from the ticket or the design. New text is marked *(proposed)* and listed under Strings.

## Scenario matrix
Each row runs on both platforms unless the platform column says otherwise.
| ID | Role / account | Precondition | Action | Expected | iOS | Android |
|---|---|---|---|---|---|---|
| S-01 | signed-in user | <data state> | <action> | <visible result, server effect> | ✓ | ✓ |
| S-02 | signed-out user | — | <same action> | <sign-in prompt, returns to the same place after> | ✓ | ✓ |
| S-03 | <role without the right> | — | <action> | <refused by the server, not only hidden> | ✓ | ✓ |
| S-04 | any | offline | <action> | <clear message + retry, nothing lost> | ✓ | ✓ |
| S-05 | any | — | double tap <primary button> | <one request, one result> | ✓ | ✓ |
| S-06 | any | app backgrounded / process killed mid-flow | return | <what is restored> | ✓ | ✓ |
| S-07 | any | — | open via deep link / push | <lands on the screen, back goes to …> | ✓ | ✓ |

## Screen states
| Screen | Loading | Empty | Error + retry | Offline | Long content | Other |
|---|---|---|---|---|---|---|
| <screen> | <skeleton / spinner, only when nothing cached> | <text + action> | <message, retry> | <…> | <40-char names, 1 / many items> | <permission denied, …> |
"n/a" is a decision: say why.

## Variants
| Variant | iOS | Android | Applies to |
|---|---|---|---|
| Minimum OS | iOS <min> | API <min> | all changed screens |
| Latest OS | iOS <latest> | API <latest> | all changed screens |
| Small screen | iPhone SE (3rd gen) | <360 dp wide device> | <screens> |
| Largest text | AX5 Dynamic Type | font scale 2.0 | <screens> |
| Dark mode | ✓ | ✓ | <screens> |
| RTL (<language>) | ✓ | ✓ | <screens>, or "app has no RTL language" |
| Tablet / rotation | <yes / locked / n/a> | <…> | |

## Strings
| Key | Default language | Translations needed | Notes (plurals, placeholders, max length) |
|---|---|---|---|
| `<key>` | <text> | <languages> | <e.g. plural forms; no string concatenation> |

## Design
- Frames used: <list>. Missing frames for: <states without a frame>.
| # | Gap between design and logic | Decision | Who confirms |
|---|---|---|---|
| G-1 | <no frame for the error state> | <built with the existing error component> | <designer / PM> |

## Data and compatibility
- Stored data: <new fields, migration, what happens on update from the current store version>
- API: <endpoints used or changed; old app versions still work?>
- Analytics: <events added or changed, names and parameters>
- Feature flag: <name, default, both states tested> | none

## Regression scope
Existing flows that share code, data or screens with this change.
| ID | Flow | Why it is at risk |
|---|---|---|
| R-01 | <flow> | <shares SavedRepository / the same cell component / the same endpoint> |

## Test mapping
| ID | Automated test (type, file) | Manual / QA |
|---|---|---|
| AC-1 | unit, `<path>` | QA screenshot |

## Out of scope
- <what this ticket deliberately does not do>

## Open questions
| # | Question | Default we build | Who decides |
|---|---|---|---|
| Q-1 | <question> | <the sensible default> | <PM / designer / backend> |

## Changes after agreement
- <YYYY-MM-DD>: <row added or changed, why> (<who>)
