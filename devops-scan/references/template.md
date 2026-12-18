# DevOps of <name>

Commit: <full 40-character SHA>
Repository: <owner/repo>
Scanned: <YYYY-MM-DD>
Previous scan: <SHA, or none>
Access used: <GitHub API (read) | none | ...>; not granted or refused: <list>

Written by `devops-scan`. It records how this repository is built, merged,
released and run at the commit and date above. It makes no judgement and
proposes no change. Claim tags: `observed` (read in a file, cited; or read
from a provider, with the query), `inferred`, `stated` (by the owner or a
document), `unknown` (looked, could not tell).

## Summary

<One page at most, readable alone: what each long-lived branch means, the
rules for merging, how a change reaches each environment and the stores, who
can release, where it runs, what watches it. Plain prose. Each sentence rests
on claims below; name their IDs in brackets, e.g. [D4.2, D11.1].>

```mermaid
flowchart LR
  %% the release flow: branches, pipelines, environments, stores
```

| Branch | Means | Deploys to | Merge rule |
| --- | --- | --- | --- |

## Coverage

| Item | Status | Claims | Coverage |
| --- | --- | --- | --- |
| 1. Hosting and runtime platform | examined | 6 | workflows, owner answers; cloud account not accessed |
| ... | | | |

Not examined, and why: <list, or "nothing">.

---

## 1. Hosting and runtime platform
Status: examined
Coverage: ...

- D1.1 [observed] ... (.github/workflows/deploy.yml:41)
- D1.2 [stated] production runs in <region> (owner)

<Sections 2 to 23 follow the same shape, each with its number and the title
from references/items.md. Tables and diagrams are welcome inside a section;
every fact in them also appears as a claim line so that it has an ID.>

---

## Open questions

<Every `unknown` claim that a person or a wider access grant could settle,
as a question, with its claim ID and who or what could answer it.>

## Retired claims

<Only in an updated scan. IDs are never reused.>
