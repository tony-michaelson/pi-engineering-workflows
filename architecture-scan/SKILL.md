---
name: architecture-scan
description: Scan a whole codebase and record its architecture as it is today in an evidence-cited architecture.md — deployables, module graph, domain model, key flows, data, contracts, runtime behaviour, application security, instrumentation, test design and repo history, across 26 fixed items. Load when asked to scan, map or document a repository's architecture, or to create or refresh its architecture.md. It describes and never judges or proposes changes (that is architecture-delta), it leaves hosting, CI, delivery and operations to devops-scan, and it is not a review of a diff or pull request.
---

# Architecture scan

Record how a codebase is built **as it is today**, in one `architecture.md`
that can live in the repository. The scan describes. It does not say whether a
choice is good, and it proposes nothing: `architecture-delta` reads this file
and makes those judgements, so a description that is wrong here becomes a wrong
judgement there.

Bundled files. Resolve their paths relative to this skill's directory, not
the repository being scanned:

- [`references/items.md`](references/items.md): the 26 items, with what to record and where to look.
- [`references/template.md`](references/template.md): the skeleton of `architecture.md`.
- [`scripts/inventory.sh`](scripts/inventory.sh), [`scripts/git-stats.sh`](scripts/git-stats.sh): mechanical counting.
- [`scripts/check-citations.py`](scripts/check-citations.py): checks the finished file.

## Ground rules

- **Code architecture only.** Hosting, packaging, environments, CI,
  delivery, monitoring and operations belong to `devops-scan`. Read their
  files only as far as an item needs (a Dockerfile's `CMD` to find an entry
  point) and record nothing else about them here.
- **Read only.** Write nothing in the target repository except the one output
  file. Do not install dependencies, build, run tests or run any of the
  repository's code or scripts; read them. Do not commit, push or open a pull
  request unless asked.
- **Never open secrets.** Skip `.env` files (other than `.env.example`), key
  files and credential stores. Record that they exist, never their contents.
- **Stay inside the repository.** Name outside systems (another repo holding
  the infrastructure, a third-party service) and mark what they hold
  `unknown`. Do not go and read them unless the developer points you there.
- **No judgement words.** "Tightly coupled", "poorly", "should", "missing"
  and "risk" do not belong in this file. Write the fact that would lead a
  reader to the word: "`billing` imports from 14 of 19 packages".

## Evidence rules

Every statement in an item section is a **claim** on its own line:

```
- A5.1 [observed] billing imports from ui (src/billing/invoice.ts:12)
```

- **ID**: `A<item>.<n>`. IDs are permanent. Never renumber, and never reuse
  the ID of a claim that was removed; list it under "Retired claims".
- **Tag**, exactly one of:
  - `observed`: you read it in the repository. It carries at least one
    citation, `path:line` or `path:line-line`, relative to the repository
    root, valid at the commit in the file's header.
  - `inferred`: a conclusion drawn from observed facts. Say from what.
  - `stated`: the owner or a document said so and the code neither confirms
    nor contradicts it. Name the source.
  - `unknown`: you looked and could not tell. Say what would settle it.
- **Absence is a claim too**, and the one most often wrong. Tag it `observed`
  and record the search in place of a citation:
  `- A10.6 [observed] no rate limiting (searched: rg -i 'rate.?limit|throttl' → 0 hits in src/, infra/)`.
- When a document and the code disagree, record both as separate claims and
  cite each. Do not pick a winner in prose.

Every item section starts with two lines:

```
Status: examined | sampled | not examined | n/a
Coverage: src/core (full), src/plugins (sampled 4 of 19)
```

`not examined` means nobody looked; `unknown` (a claim tag) means someone
looked and could not tell. Keep them apart. `n/a` is for a conditional item
whose subject is absent, with the search that showed it. `Coverage` is
required for `examined` and `sampled`.

## Workflow

Keep working notes in a scratch directory **outside** the repository (for
example `${TMPDIR:-/tmp}/architecture-scan-<repo>-<sha7>/`), one file per
item, written as you go. A scan is long; the notes are what survive a context
reset, and the final file is built from them, not from memory.

1. **Scope.** Record the commit SHA and whether the tree is dirty (scan the
   commit; say so if uncommitted changes exist). Find an existing
   `architecture.md` / `ARCHITECTURE.md` (root or `docs/`). If one exists
   with a `Commit:` header from an earlier scan, this run is an **update**
   (below). If one exists that was written by hand, do not overwrite it: it
   is evidence for item 24, and you ask where the scan should be written.
   Otherwise the output is `architecture.md` at the repository root unless
   told otherwise.
2. **Inventory.** Run `inventory.sh <repo> <scratch>` and
   `git-stats.sh <repo> <scratch>`. Read their output before any source
   file. From it, decide which conditional items (19, 20, 21) apply.
3. **Ask the owner once.** Put the questions in `references/items.md`
   ("Questions for the owner") in a single message, dropping any the
   repository already answers. Answers become `stated` claims. A question
   left unanswered, or a run with nobody to ask, becomes an `unknown` claim
   and a line under Open questions. Never fill these in by guessing.
4. **Orient, outside in**: items 2 to 7 (deployables, stack, repository map,
   module graph, style and layering, domain model).
5. **Trace three to five flows** (item 8) before the remaining items: the
   flow the system exists for, one write path that changes stored state, one
   path that crosses a process or service boundary, and one failure path.
   Each trace produces cited evidence for items 9 to 16; file it in their
   notes as you go.
6. **Remaining items**, 9 to 26, in order. Read `references/items.md` for
   each one before starting it.
7. **Write** the file from the notes, using `references/template.md`. All 26
   item sections appear, in order, with their numbers, even when the status
   is `n/a` or `not examined`.
8. **Verify.** Run
   `check-citations.py <architecture.md> --repo <repo>` and fix every
   problem it reports; rerun until clean. Then tell the developer: where the
   file is, the count of items by status, the open questions, and anything
   `not examined` with the reason.

On a large repository, items 9 to 25 are independent once step 5 is done. If
the host has subagents, one per item (or small group) may write that item's
notes file, given the scratch directory, `items.md` and these evidence rules;
you still write the final file and run the check yourself.

## Sampling

Read in full what is small or central: entry points, composition roots,
shared kernels, schema and migration directories. Sample
what is large and repetitive (handlers, components, plugins): pick the
largest, the most changed (`hotspots.txt`), the most imported, and one
ordinary example, and say so in `Coverage`. A claim about "all" of something
needs a full read or a search that covers it; from a sample, write "in the 4
sampled".

## Updating an existing scan

1. Read the old file and its `Commit:`. `git diff --stat <old>..HEAD` shows
   where to look first.
2. Re-verify every claim against the new commit. Unchanged claims keep their
   ID and text; fix their line numbers. A claim that is no longer true is
   removed and listed under "Retired claims" with the commit and a
   half-line reason. New facts get new IDs, continuing each item's count.
3. Re-run both scripts, re-ask only owner questions whose answers were
   `unknown`, and set `Previous scan:` in the header.
4. Tell the developer what was added, changed and retired.

## Finishing

The file is done when the check passes and the summary at its top can be
read alone. Do not append recommendations, a "next steps" list or a quality
score. If the developer asks what should change, that is `architecture-delta`.
