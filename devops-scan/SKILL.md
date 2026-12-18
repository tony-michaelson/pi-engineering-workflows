---
name: devops-scan
description: Scan how a codebase is built, merged, released and run, and record it as it is today in an evidence-cited devops.md — hosting, environments, branch model, merge rules as configured and as practised, CI definition and live state, deploy and release flow, mobile store distribution, secrets, infrastructure security, data operations, observability and operations, across 23 fixed items. Load when asked to scan, map or document a repository's DevOps, CI/CD, branching, merge policy, release flow or infrastructure, or to create or refresh its devops.md. It describes and never judges or proposes changes, it leaves the architecture of the code to architecture-scan, and it changes no setting, pipeline or environment.
---

# DevOps scan

Record how a codebase gets from a developer's branch to production, and how
it is run there, **as it is today**, in one `devops.md` that can live in the
repository. The scan describes. It does not say whether a practice is good
and proposes nothing: a later delta skill reads this file and makes those
judgements, so a description that is wrong here becomes a wrong judgement
there.

The architecture of the code (modules, domain, data model, contracts) belongs
to `architecture-scan`. If its `architecture.md` exists, read item 2 of it
for the list of deployables and use the same names.

Bundled files. Resolve their paths relative to this skill's directory, not
the repository being scanned:

- [`references/items.md`](references/items.md): the 23 items, with what to record and where to look.
- [`references/template.md`](references/template.md): the skeleton of `devops.md`.
- [`scripts/inventory.sh`](scripts/inventory.sh): repository files and git refs that bear on DevOps.
- [`scripts/github-facts.sh`](scripts/github-facts.sh): read-only GitHub settings, rules, pull requests
  and workflow runs.
- [`scripts/check-citations.py`](scripts/check-citations.py): checks the finished file.

## Ground rules

- **Change nothing.** No setting, rule, branch, tag, workflow run, deploy,
  environment or secret is created, edited, re-run, cancelled or deleted.
  Provider calls are reads only. Write nothing in the repository except the
  one output file, and do not commit, push or open a pull request unless
  asked.
- **Access is granted, never assumed.** Before any provider call, ask once
  which read-only access this scan may use: the GitHub API through `gh`
  (the default ask), another CI provider's API, a cloud provider's CLI.
  Use only what was granted. App Store Connect and Google Play Console are
  never accessed: ask the owner and record the answers as `stated`.
- **Never read secret values.** Record that a secret or variable exists, and
  its name, never its value. Skip `.env` files (other than `.env.example`),
  key files, keystores and provisioning profiles; record that they exist.
  Do not print tokens or the environment.
- **No names of people.** Record roles and counts ("3 administrators", "1
  person has submitted the last 12 store builds"), not individuals, unless
  the owner asks.
- **Do not run the repository's code**, its build, its deploy scripts or its
  CI locally. Read them.
- **No judgement words.** "Unprotected", "risky", "should", "missing" and
  "slow" do not belong in this file. Write the fact: "the default branch has
  no rule requiring a pull request (queried: ...)".

## Evidence rules

Every statement in an item section is a **claim** on its own line:

```
- D5.2 [observed] main requires 1 approval and the check `ci / test` (queried: gh api repos/o/r/rules/branches/main, 2026-12-18)
```

- **ID**: `D<item>.<n>`. IDs are permanent. Never renumber, and never reuse
  the ID of a claim that was removed; list it under "Retired claims".
- **Tag**, exactly one of:
  - `observed`: you read it. It carries one of: a file citation, `path:line`
    or `path:line-line`, valid at the commit in the header; a provider read,
    `(queried: <the call>, <date>)`; or, for an absence, the search,
    `(searched: <what and where> → 0 hits)`.
  - `inferred`: a conclusion drawn from observed facts. Say from what.
  - `stated`: the owner or a document said so and nothing read confirms or
    contradicts it. Name the source.
  - `unknown`: you looked and could not tell. Say what would settle it. A
    provider call that was refused (403, 404 on an admin endpoint) is
    `unknown`, with the call named; it is not evidence of absence.
- **Configured and practised are separate claims.** What a rule says and
  what the last fifty merges did are recorded apart, each with its own
  evidence, even when they agree.
- When a document, a setting and the history disagree, record each and cite
  each. Do not pick a winner in prose.

Every item section starts with:

```
Status: examined | sampled | not examined | n/a
Coverage: .github/workflows (full), GitHub API (repo, rules, 50 PRs, 100 runs); cloud account not accessed
```

`not examined` means nobody looked; `unknown` (a claim tag) means someone
looked and could not tell. `n/a` is for a conditional item whose subject is
absent, with the search that showed it. `Coverage` is required for
`examined` and `sampled`, and names every source that was **not** available.

## Workflow

Keep working notes in a scratch directory **outside** the repository, one
file per item, written as you go. The final file is built from the notes,
not from memory.

1. **Scope.** Record the commit SHA, the hosting slug (`owner/repo`, from the
   remote), and whether the infrastructure is defined in this repository. If
   it lives in another repository, name it; scan that one in a run of its
   own unless the developer points this run at it. Find an existing
   `devops.md` (root or `docs/`): one with a `Commit:` header from an
   earlier scan makes this run an **update** (below); a hand-written one is
   never overwritten, it is evidence for item 23 and you ask where to write.
2. **Access.** Ask the access question above, once.
3. **Inventory.** Run `inventory.sh <repo> <scratch>`, and, if GitHub access
   was granted, `github-facts.sh <owner/repo> <scratch>`. Read
   `github-status.txt` first: it lists which calls were refused. From the
   output decide whether the conditional item (12, mobile) applies.
4. **Ask the owner once.** Put the questions in `references/items.md`
   ("Questions for the owner") in one message, dropping any the inventory
   already answers. Answers become `stated` claims; unanswered ones become
   `unknown` claims and open questions. Never fill them in by guessing.
5. **Trace one change** from a merged pull request to production, and to
   the stores if there is a mobile app: pick a recent, ordinary merge and
   follow it through the pipeline runs, the deploy and the release, citing
   each step. Do this before items 4 to 12 and file what it shows under
   them. Where the trail ends (a manual step, a system you cannot read),
   record where.
6. **Items 1 to 23**, in order. Read `references/items.md` for each one
   before starting it.
7. **Write** the file from the notes, using `references/template.md`. All 23
   item sections appear, in order, with their numbers, even when `n/a` or
   `not examined`.
8. **Verify.** Run `check-citations.py <devops.md> --repo <repo>`, fix what
   it reports and rerun until clean. Then tell the developer: where the file
   is, the count of items by status, which sources were refused or not
   granted, and the open questions.

## Updating an existing scan

Re-verify every claim against the new commit and fresh provider reads.
Unchanged claims keep their ID; update their line numbers and query dates. A
claim no longer true is removed and listed under "Retired claims" with the
commit and a half-line reason. New facts get new IDs. Set `Previous scan:`
and tell the developer what was added, changed and retired.

## Finishing

The file is done when the check passes and the summary at its top can be
read alone. Do not append recommendations, a "next steps" list or a score.
