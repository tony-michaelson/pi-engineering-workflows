---
name: architecture-delta-specs
description: Turn the gaps recorded in architecture-delta.md into work that can be picked up — group them into work packages, order them so that the code keeps working and shipping while they are closed, and write one spec brief per package plus an initiative file that tracks them. Requires an architecture-delta.md written by architecture-delta. Load when asked to plan, specify or write specs for closing an architecture delta, for a refactoring or migration plan toward a target architecture, or to turn architecture gaps into specs or tickets. It proposes the packages and asks the engineer to confirm; it writes briefs and changes no code, it leaves hosting, CI and delivery gaps to devops-delta-specs, and it leaves the full spec and the ladder of each package to the spec and ladder skills.
---

# Architecture delta specs

`architecture-scan` recorded today's state. `architecture-delta` recorded the target the
engineer chose and the gaps between the two. This skill turns those gaps
into **work packages**, each with a **spec brief**: what is wrong today, the
target, a proposed way to get there, and how to tell it is done. An
**initiative file** lists the packages in order and shows where every gap
went.

A brief is a starting point somebody can claim. A small package is
implemented straight from its brief. A large one is taken through the `spec`
skill, which turns the brief into a full spec, and then the `ladder` skill.

Bundled files. Resolve their paths relative to this skill's directory, not
the repository being worked on:

- [`references/brief-template.md`](references/brief-template.md): the skeleton of a spec brief.
- [`references/initiative-template.md`](references/initiative-template.md): the skeleton of the initiative file.
- [`scripts/check-specs.py`](scripts/check-specs.py): checks the initiative and briefs against the
  delta.

## Before you start

1. **Find the delta.** Look for `architecture-delta.md` beside `architecture.md` (root,
   then `docs/`). If there is none, stop and say that `architecture-delta` must
   run first. Do not decide targets here.
2. **Check it is usable.** Run the delta's own checker if `architecture-delta`
   is installed; if it reports problems, show them and stop. If the delta has
   no decision with the verdict `gap`, say so and stop: there is nothing to
   specify. Tell the engineer how many decisions are `pending`, `deferred`
   or `cannot judge`: those produce no work here, and the plan will be
   incomplete until they are settled.
3. **Check it is current.** Compare the delta's `Scan commit:` with `HEAD`.
   If commits since then touched the modules the gaps concern, say which,
   and ask whether to refresh the scan and delta first or to proceed.
4. **Find the specs directory.** Use the repository's existing one (`specs/`
   at the root, else `docs/specs/`); if there is none, propose `specs/` and
   ask. An existing `architecture-delta.initiative.md` there makes this run an
   **update** (below).

## Ground rules

- **Targets come from the delta; facts come from the scan.** A brief states
  no target the delta does not hold and no as-is fact without a scan claim
  ID. To make an approach concrete you may read the code the cited claims
  name and its callers. Do not run it, and do not correct the scan from what
  you read: if the code contradicts a claim, say so in the brief's open
  questions and in the report.
  A fact you read there and use in a brief carries its `path:line`.
- **Change nothing.** Write only the initiative file and the briefs. Never
  overwrite a file in the specs directory that this skill did not write:
  pick another stem. Do not
  edit `architecture.md` or `architecture-delta.md`, change code or
  configuration, or start closing a gap. Do not commit, push or open a pull
  request unless asked.
- **Every gap has one home.** Each decision whose verdict is `gap` is in
  exactly one package or is `parked` with a reason. None is dropped and none
  is in two packages.
- **A proposal is labelled as one.** The approach in a brief is yours, not
  the engineer's decision. Where the approach turns on a choice the delta
  did not make, write it as a `Fork:` with what each branch costs. Never
  settle a fork silently.
- **Code architecture only.** Gaps in hosting, CI, delivery and operations
  belong to `devops-delta-specs`. Where a package here needs one of those
  (a boundary rule added to the gate), say so under "Depends on".
- **Never read secret values**, and no names of people: roles and counts.

## Forming the packages

A package is a set of gaps that one change closes and one person or pair can
own. Group by what has to be touched together, not by scan item:

- Gaps that change the same code go together (the module rules of AT5 and
  the layer rules of AT6 for one module; the error model of AT12.1 and the
  entry-point handler of AT2.2).
- A gap that spans the codebase (one error model, one logger, strict
  types) is one package for the mechanism and its first use, with the
  remaining call sites as a counted burn-down inside it, not a package per
  module.
- A gap that only makes sense once another is closed goes after it, in the
  same package if they ship together, otherwise in a later one.
- Do not mix priorities. A `now` gap does not wait in a package of `later`
  gaps. A gap that a higher-priority gap depends on takes that higher
  priority, and the plan says so.
- A package has one outcome that can be said in a sentence and checked. If
  the sentence needs "and", split it.
- `later` gaps are `parked` by default, with the reason "priority later",
  unless a package depends on them. The engineer may pull any of them into
  a package.

Give each package a **size**: `small` (one pull request, no fork; it is
implemented from the brief) or `spec` (several steps, a data or interface
migration, or a fork to settle; it goes through the `spec` skill).

### Ordering

Order packages by the delta's "Gaps in order", then apply these, which
override it:

- **Every step ships.** After each step the gate passes and the system can
  be released. No package needs a long-lived branch or a freeze.
- **Safety net first.** Where the code to be changed has no test through
  its public interface, the first step adds one that pins today's
  behaviour.
- **Rule, then burn-down.** A structural rule (no cycles, layer direction,
  size limits, strict types) is first enforced by a tool with today's
  violations listed as exceptions, so nothing new is added; the exceptions
  are then removed in counted steps. The package is done when the list is
  empty.
- **New beside old.** A replacement (a new error model, adapter, store or
  interface) is introduced beside what it replaces, callers move over in
  steps, and the old one is deleted last. Interfaces and schemas change by
  expand, migrate, contract.
- **Foundations before dependents.** A package that others build on (the
  composition root, the port for a dependency, the public interface of a
  module) comes before the packages that use it.
- **Hotspots first.** Among packages of equal priority, the one touching
  the files the scan lists as hotspots goes first.

## Workflow

1. **Read** the delta: every `gap` decision with its target, as-is, gap,
   cost and priority; "Gaps in order" with its dependencies; "Context".
2. **Propose the plan** as one table: package, outcome in a sentence, the
   decisions it closes, size, priority, what it depends on. List the parked
   gaps under it. Ask the engineer to confirm in one prompt. `ok` accepts
   the plan; otherwise they say what to merge, split, move, reorder, park or
   un-park. Change the plan and show it again until they accept. Write no file
   before the plan is accepted; an empty reply is not acceptance. With a
   structured question tool, offer "Accept the plan (Recommended)" and
   "Change it", and take the changes in free text.
3. **Fill in who and when.** The initiative's `owner:` and each brief's
   `requester:` are the engineer's login: the part of `git config
   user.email` before the `@`. Ask only if that is empty. Ask once whether
   the initiative has a target date; none is a valid answer.
4. **Write the initiative file** from `references/initiative-template.md`,
   named `architecture-delta.initiative.md`, in the specs directory.
5. **Write one brief per package** from `references/brief-template.md`, in
   the same directory, in plan order. The stem names the outcome in two to
   five words (`no-import-cycles`, `one-error-model`). For each:
   read the code its claims cite, write the approach as ordered steps that
   each leave the gate passing, and derive the acceptance criteria from the
   decisions (next section). Do not stop to ask about a fork: record it in
   the brief.
6. **Verify.** Run `check-specs.py <initiative file> --delta
   <architecture-delta.md>`, fix what it reports, rerun until clean.
7. **Report:** where the files are; the packages in order with their size;
   the count of gaps packaged and parked; every `Fork:` and open question
   that needs the engineer, by brief; and the first package to pick up. If
   that package's size is `spec`, offer to start the `spec` skill on its
   brief.

## Acceptance criteria

Each brief ends in numbered criteria that are either true or false:

- At least one per decision the package closes, naming the decision ID.
- Stated as what a reader could observe: a rule in a tool's configuration
  with an empty exception list, a count from a search that is zero, a test
  that exists and passes, a file or symbol that is gone. Not "cleaner", not
  "refactored".
- One criterion says behaviour is unchanged, and how that is known (the
  tests that pin it), unless changing behaviour is the point.
- The last criterion of every brief is the same: `architecture-scan` is
  rerun, and `architecture-delta` updated against it gives the verdict `met`
  for each decision the package closes.

## Updating

With an existing `architecture-delta.initiative.md`:

- Read the current delta. A decision that was in a package and is now `met`
  moves from "Coverage" to "Closed" with the date. A package whose decisions
  are all closed is marked `done` in the package table; one whose brief has
  gained an `owner:` or lost its `kind:` is marked `claimed`.
- A new gap is proposed for an existing package that has not been started,
  or for a new package. Ask as in step 2, showing only what changed.
- Never rewrite a brief that has been claimed: one whose frontmatter no
  longer says `kind: request-for-spec`, or that has an `owner:`. Report the
  new gap to its owner's attention in the summary instead.
- A brief nobody has claimed is rewritten when its decisions' targets
  changed.

## Finishing

Done means the check passes and the engineer has the report. Do not write
ladders, open tickets or start implementing unless asked.
