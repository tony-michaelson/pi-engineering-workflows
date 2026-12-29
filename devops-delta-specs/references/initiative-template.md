---
status: design
owner: <login>
# target_date: <YYYY-MM-DD>   # only if the engineer gave one
---

# Close the DevOps delta of <name>

Delta: <path to devops-delta.md>
Scan commit: <full 40-character SHA from the delta's Scan commit: header>
Planned: <YYYY-MM-DD, and later dates of updates>

<One paragraph: what this program is for, in plain words. The target state
the engineer chose for how this code is built, merged, released and run,
and the handful of changes that matter most in getting there.>

Written by `devops-delta-specs`. Each package below has a full spec in this
directory, which goes to the ladder skill.

## Packages, in order

| # | Spec | Outcome | Priority | Depends on | Blast radius | State |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `required-gate-on-main` | Every change reaches main through a pull request with the gate required | now | | proceed | open |
| 2 | ... | | | | | planned |

State is `planned` (in the plan, spec not yet written), `open` (spec
written), `started` (a ladder exists beside the spec) or `done` (every
decision it closes is `met` in the delta). Blast radius is `proceed`,
`review recommended` or `review required`, and empty while `planned`.

## Coverage

<Every decision whose verdict is `gap` in the delta, once: the spec that
closes it, or `parked` with the reason.>

| Decision | Spec | Note |
| --- | --- | --- |
| DT5.1 | `required-gate-on-main` | |
| DT21.3 | parked | priority later |

## Needs the engineer

<One line per `Fork:` or `Open question:` still open, and per spec whose
blast radius asks for review before planning: the spec's stem and the
question's title. The detail stays in the spec. "Nothing." when there is
none.>

## Not planned here

<Counts of decisions that are `pending`, `deferred` or `cannot judge` in the
delta, and what would settle them. They produce no work until then.>

## Closed

<Only after an update: decisions that were in a package and are now `met`,
with the date.>
