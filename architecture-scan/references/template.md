# Architecture of <name>

Commit: <full 40-character SHA>
Scanned: <YYYY-MM-DD>
Previous scan: <SHA, or none>
Tree at scan: <clean | N uncommitted changes, not scanned>

Written by `architecture-scan`. It records what the repository holds at the
commit above. It makes no judgement and proposes no change. Claim tags:
`observed` (read in the code, cited), `inferred`, `stated` (by the owner or a
document), `unknown` (looked, could not tell).

## Summary

<One page at most, readable alone: what the system is and who uses it, what
runs, the main modules, where the data lives, how a change reaches
production. Plain prose. Each sentence rests on claims below; name their IDs
in brackets, e.g. [A2.1, A9.3].>

```mermaid
flowchart LR
  %% one level only: deployables, stores, queues, outside services
```

## Coverage

| Item | Status | Claims | Coverage |
| --- | --- | --- | --- |
| 1. Purpose, users, requirements and constraints | examined | 9 | README, docs/, owner answers |
| ... | | | |

Not examined, and why: <list, or "nothing">.

---

## 1. Purpose, users, requirements and constraints
Status: examined
Coverage: README.md (full), docs/ (full), owner answers

- A1.1 [stated] ... (README.md:3)
- A1.2 [unknown] availability target; no SLO document found, owner not asked

## 2. Deployables and runtime topology
Status: examined
Coverage: ...

| Deployable | Entry point | Packaging | Runs on | Talks to |
| --- | --- | --- | --- | --- |

- A2.1 [observed] ...

<Sections 3 to 27 follow the same shape, each with its number and the title
from references/items.md. Tables and diagrams are welcome inside a section;
every fact in them also appears as a claim line so that it has an ID.>

---

## Open questions

<Every `unknown` claim that a person could settle, as a question, with its
claim ID and who could answer it.>

- A1.2: What availability is the service expected to meet? (owner)

## Retired claims

<Only in an updated scan. IDs are never reused.>

- A5.3 retired at <sha7>: the `shared/` package was removed.
