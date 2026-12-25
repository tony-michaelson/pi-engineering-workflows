# DevOps target and delta of <name>

Scan: <path to devops.md>
Scan commit: <full 40-character SHA from the scan's Commit: header>
Scan date: <the scan's Scanned: date>
Previous scan commit: <SHA, or none>
Decided: <YYYY-MM-DD, and later dates of continued sessions>
Decided by: <role, e.g. "lead engineer">

Written by `devops-delta`. For each item of the scan it records the target
the engineer decided on, the as-is facts from the scan (claim IDs in
brackets), and whether there is a gap. Decision tags: `accepted` (the skill's
recommendation), `chosen` (another listed answer), `custom` (the engineer's
own), `deferred`, `n/a`, `pending`. Verdicts: `met`, `gap`, `cannot judge`.

## Summary

<Half a page, readable alone: the target in plain prose (what each branch
means, how a change is merged, how it reaches each environment and the
stores, who can release), then the largest gaps. Name decision IDs in
brackets, e.g. [DT4.1, DT11.1].>

| Branch | Will mean | Will deploy to | Merge rule |
| --- | --- | --- | --- |

## Context

- Team size: <n> (<engineer | scan claim>)
- Users: <pre-launch | internal | paying users>
- Release cadence wanted: <...>
- Compliance: <none | ...>

<Each line ends with its source: the engineer, or a scan claim ID.>

## Progress

| Item | Decisions | Met | Gap | Cannot judge | Deferred | Pending |
| --- | --- | --- | --- | --- | --- | --- |
| 1. Hosting and runtime platform | 3 | 2 | 1 | 0 | 0 | 0 |
| ... | | | | | | |

---

## 1. Hosting and runtime platform

- DT1.1 [accepted] <the target, stated as a fact about the future repository>
  Why: <the engineer's reason, or "recommendation accepted">
  As-is: <the relevant scan facts> [D1.1, D1.3]
  Verdict: met
- DT1.2 [chosen] <target>
  Why: ...
  As-is: ... [D1.4]
  Verdict: gap
  Gap: <what differs between today and the target>
  Cost of leaving it: <what it costs, with claim IDs where the scan shows it>
  Priority: now | next | later
- DT1.3 [deferred] <the question>
  Revisit: <when, or what must be known first>
- DT1.4 [n/a] <why it does not apply> [D1.2]
- DT1.5 [pending] <the question>

<Sections 2 to 23 follow the same shape, each with its number and the title
from the scan. An item whose subject is absent keeps its section, with each
decision `n/a` and the claim that shows it.>

---

## Gaps in order

<Every decision whose verdict is `gap`, once, in the order agreed with the
engineer. Gaps that others depend on come first.>

| # | Decision | Gap | Priority | Depends on |
| --- | --- | --- | --- | --- |
| 1 | DT5.1 | ... | now | |

## Cannot judge yet

<Each `cannot judge` decision with the scan claim or missing access that
would settle it.>
