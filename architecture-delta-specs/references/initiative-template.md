---
status: design
owner: <login>
# target_date: <YYYY-MM-DD>   # only if the engineer gave one
---

# Close the architecture delta of <name>

Delta: <path to architecture-delta.md>
Scan commit: <full 40-character SHA from the delta's Scan commit: header>
Planned: <YYYY-MM-DD, and later dates of updates>

<One paragraph: what this program is for, in plain words. The target state
the engineer chose for the architecture of this code, and the handful of
changes that matter most in getting there.>

Written by `architecture-delta-specs`. Each package below has a spec brief in this
directory. A brief of size `small` is implemented as it stands; one of size
`spec` goes through the spec skill and then the ladder skill.

## Packages, in order

| # | Brief | Outcome | Size | Priority | Depends on | State |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `no-import-cycles` | The gate rejects any import of another package's internal files | spec | now | | open |
| 2 | ... | | | | | |

State is `open`, `claimed` (the brief has an owner) or `done` (every decision
it closes is `met` in the delta).

## Coverage

<Every decision whose verdict is `gap` in the delta, once: the brief that
closes it, or `parked` with the reason.>

| Decision | Brief | Note |
| --- | --- | --- |
| AT5.1 | `no-import-cycles` | |
| AT19.6 | parked | priority later |

## Needs the engineer

<One line per `Fork:` or open question that blocks starting a package: the
brief's stem and the question's title. The detail stays in the brief.
"Nothing." when there is none.>

## Not planned here

<Counts of decisions that are `pending`, `deferred` or `cannot judge` in the
delta, and what would settle them. They produce no work until then.>

## Closed

<Only after an update: decisions that were in a package and are now `met`,
with the date.>
