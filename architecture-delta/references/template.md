# Target architecture and delta of <name>

Scan: <path to architecture.md>
Scan commit: <full 40-character SHA from the scan's Commit: header>
Scan date: <the scan's Scanned: date>
Previous scan commit: <SHA, or none>
Decided: <YYYY-MM-DD, and later dates of continued sessions>
Decided by: <role, e.g. "lead engineer">

Written by `architecture-delta`. For each item of the scan it records the target
the engineer decided on, the as-is facts from the scan (claim IDs in
brackets), and whether there is a gap. Decision tags: `accepted` (the skill's
recommendation), `chosen` (another listed answer), `custom` (the engineer's
own), `deferred`, `n/a`, `pending`. Verdicts: `met`, `gap`, `cannot judge`.

## Summary

<Half a page, readable alone: the target in plain prose (what runs, the
modules and which way they may depend on each other, where the rules of the
business live, where data lives and who owns it), then the largest gaps.
Name decision IDs in brackets, e.g. [AT5.3, AT6.1].>

```mermaid
flowchart LR
  %% the target: modules or layers and the allowed dependency directions
```

## Context

- Team size: <n> (<engineer | scan claim>)
- Users: <pre-launch | internal | paying users>
- Expected lifetime: <...>
- Quality priorities, in order: <from AT1.2>
- Compliance: <none | ...>

<Each line ends with its source: the engineer, or a scan claim ID.>

## Progress

| Item | Decisions | Met | Gap | Cannot judge | Deferred | Pending |
| --- | --- | --- | --- | --- | --- | --- |
| 1. Purpose, users, requirements and constraints | 4 | 2 | 1 | 1 | 0 | 0 |
| ... | | | | | | |

---

## 1. Purpose, users, requirements and constraints

- AT1.1 [accepted] <the target, stated as a fact about the future repository>
  Why: <the engineer's reason, or "recommendation accepted">
  As-is: <the relevant scan facts> [A1.1, A1.3]
  Verdict: met
- AT1.2 [chosen] <target>
  Why: ...
  As-is: ... [A1.4]
  Verdict: gap
  Gap: <what differs between today and the target>
  Cost of leaving it: <what it costs, with claim IDs where the scan shows it>
  Priority: now | next | later
- AT1.3 [deferred] <the question>
  Revisit: <when, or what must be known first>
- AT1.4 [n/a] <why it does not apply> [A1.2]
- AT1.5 [pending] <the question>

<Sections 2 to 26 follow the same shape, each with its number and the title
from the scan. An item whose subject is absent keeps its section, with each
decision `n/a` and the claim that shows it.>

---

## Gaps in order

<Every decision whose verdict is `gap`, once, in the order agreed with the
engineer. Gaps that others depend on come first.>

| # | Decision | Gap | Priority | Depends on |
| --- | --- | --- | --- | --- |
| 1 | AT5.2 | ... | now | |

## Cannot judge yet

<Each `cannot judge` decision with the scan claim or missing access that
would settle it.>
