---
name: architecture-delta-specs
description: Turn the gaps recorded in architecture-delta.md into full specs — group them into work packages, order them so that the code keeps working and shipping while they are closed, and write one complete ten-section spec per package plus an initiative file that tracks them. Requires an architecture-delta.md written by architecture-delta. Load when asked to plan, specify or write specs for closing an architecture delta, for a refactoring or migration plan toward a target architecture, or to turn architecture gaps into specs. It proposes the packages and asks the engineer to confirm, writes each spec in the format of the spec skill, and asks the engineer to settle the design forks with a recommendation for each; it changes no code, leaves hosting, CI and delivery gaps to devops-delta-specs, and leaves the ladder of each spec to the ladder skill.
---

# Architecture delta specs

`architecture-scan` recorded today's state. `architecture-delta` recorded the target the
engineer chose and the gaps between the two. This skill turns those gaps
into **work packages** and writes a **full spec** for each one: the
ten-section domain document that the `spec` skill defines, ready for the
`ladder` skill. An **initiative file** lists the packages in order and shows
where every gap went.

The output of this skill is the full spec. It does not write briefs, stubs
or `request-for-spec` files, and a package does not need a separate run of
the `spec` skill afterwards.

Bundled files. Resolve their paths relative to this skill's directory, not
the repository being worked on:

- [`references/spec-template.md`](references/spec-template.md): the ten sections, and what each takes from the delta and the scan.
- [`references/initiative-template.md`](references/initiative-template.md): the skeleton of the initiative file.
- [`scripts/check-specs.py`](scripts/check-specs.py): checks the initiative and specs against the
  delta.

The `spec` skill is the definition of the ten sections and of the concision
pass. Load it before writing the first spec and follow it wherever this
skill is silent. What differs here is where the content comes from: the
`spec` skill draws it out of the engineer by asking, and this skill takes it
from the delta, the scan and the code, and asks only for what those do not
hold.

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
   ask. An existing `architecture-delta.initiative.md` there makes this run a
   **continuation or update** (below).

## Ground rules

- **Targets come from the delta; facts come from the scan and the code.** A
  spec states no target the delta does not hold. An as-is fact carries its
  scan claim ID (`[A5.4]`). To write the design you read the code the cited
  claims name, its callers and its tests; a fact you take from there carries
  its `path:line`. Do not run the code, and do not correct the scan from
  what you read: if the code contradicts a claim, say so in the spec and in
  the report.
- **Nothing is invented.** A section is filled from the delta, the scan, the
  code or the engineer's answer. What none of them holds is written as an
  `Open question:` with the role that can answer it, or as
  `N/A: <reason>` when the section does not apply. This matters most for the
  user narrative, numbers and success metrics: never make up a person, a
  figure or a metric to fill a section.
- **A design choice is marked.** Where the design turns on a choice the
  delta did not make, write it as a `Fork:` with what each branch costs and
  `Recommended:` naming the branch you would take and why. A fork that
  shapes the whole design goes in section 5; one inside a step goes in
  section 8. It becomes a `Decision:` only when the engineer
  answers (workflow step 6). Never settle a fork silently, and do not
  record your recommendation as the engineer's decision.
- **Change nothing else.** Write only the initiative file and the specs.
  Never overwrite a file in the specs directory that this skill did not
  write: pick another stem. Do not edit `architecture.md` or
  `architecture-delta.md`, change code or configuration, or start closing a
  gap. Do not commit, push or open a pull request unless asked.
- **Every gap has one home.** Each decision whose verdict is `gap` is in
  exactly one package or is `parked` with a reason. None is dropped and none
  is in two packages.
- **Code architecture only.** Gaps in hosting, CI, delivery and operations
  belong to `devops-delta-specs`. Where a package here needs one of those
  (a boundary rule added to the gate), say so under "Depends on".
- **Never read secret values**, and no names of people: roles and counts.

## Forming the packages

A package is a set of gaps that one change closes and one person or pair can
own. Each package becomes one spec. Group by what has to be touched
together, not by scan item:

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
- A package is worth a spec. A gap closed by one small change with no
  design in it joins the package whose code it touches; it does not get a
  spec of its own unless nothing else touches that code.
- `later` gaps are `parked` by default, with the reason "priority later",
  unless a package depends on them. The engineer may pull any of them into
  a package.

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

1. **Read** the delta: every `gap` decision with its target, why, as-is,
   gap, cost and priority; "Gaps in order" with its dependencies; "Context".
2. **Propose the plan** as one table: package, outcome in a sentence, the
   decisions it closes, priority, what it depends on. List the parked gaps
   under it and say how many specs will be written. Ask the engineer to
   confirm in one prompt. `ok` accepts the plan; otherwise they say what to
   merge, split, move, reorder, park or un-park, or name the packages to
   write now and leave the rest planned. Change the plan and show it again
   until they accept. Write no file before the plan is accepted; an empty
   reply is not acceptance. With a structured question tool, offer "Accept
   the plan (Recommended)" and "Change it", and take the changes in free
   text.
3. **Fill in who and when.** The initiative's `owner:` is the engineer's
   login: the part of `git config user.email` before the `@`. Ask only if
   that is empty. Ask once whether the initiative has a target date; none is
   a valid answer.
4. **Write the initiative file** from `references/initiative-template.md`,
   named `architecture-delta.initiative.md`, in the specs directory, with every
   package in the state `planned`.
5. **Write one full spec per package**, in plan order, from
   `references/spec-template.md`, in the same directory. The stem names the
   outcome in two to five words (`no-import-cycles`, `one-error-model`).
   For each package:
   a. Read the delta entries of its decisions, the scan claims they cite,
      and the code, callers and tests those claims name.
   b. Write all ten sections (next section). Do not stop to ask about a
      fork or a missing fact: mark it and go on.
   c. Run the `spec` skill's concision pass on the file: one home per fact,
      the approval surface marked, the triad checked.
   d. Assess its blast radius with the `spec` skill's seven dimensions and
      record the verdict (`proceed`, `review recommended`, `review
      required`) in the initiative's package table. Do not open a pull
      request for it.
   e. Set the package's state to `open` in the initiative and save both
      files, so that a run that stops here can be continued.
   Where subagents are available, a spec may be written by one, given the
   package's delta entries, the cited scan sections, the template and these
   rules. Review what it returns against the ground rules before saving it.
6. **Settle the forks with the engineer.** When the specs are written, go
   through them in plan order. For each spec that has a `Fork:`, show the
   outcome in a line and its forks, at most four to a prompt, each with the
   branches, what each costs, and your recommendation first. `ok` accepts
   every recommendation shown; otherwise they choose a branch, answer in
   their own words, or say `later`. With a structured question tool, list
   the recommendation first and label it "(Recommended)". Rewrite each
   settled fork in its spec as a `Decision:` with the reason, the date and
   the engineer's role, and change the parts of the design that followed
   from the other branch.
   `later`, an empty reply and an unanswered prompt leave it a `Fork:`.
   `accept the rest` takes every remaining recommendation; `stop` ends the
   step and leaves the remaining forks open. An `Open question:` whose
   owner is the engineer's own role is asked in the same prompts, with no
   recommendation; an answer replaces the question with the fact, marked as
   stated by the engineer. Questions owned by another role stay open.
7. **Recheck what the answers changed.** For each spec edited in step 6,
   rerun the one-home-per-fact check over the sections that changed and
   assess the blast radius again; an open fork counts toward its "open
   questions" dimension, a settled one does not.
8. **Verify.** Run `check-specs.py <initiative file> --delta
   <architecture-delta.md>`, fix what it reports, rerun until clean.
9. **Report:** where the files are; the packages in order with their state
   and blast-radius verdict; the count of gaps specified and parked; every
   `Fork:` and `Open question:` still open, by spec; which specs need
   review before planning and why; and the first spec to take to the
   `ladder` skill. Say that an editorial pass (`doc-review`) and a cold read
   by a second model are recommended for each spec and have not been run.

## What each spec holds

The ten sections are those of the `spec` skill, with its headings, in its
order. `references/spec-template.md` says what each one takes from the
delta, the scan and the code. The rules that are particular to a spec
written from a delta:

- **The header** names the decisions the spec closes, its priority, and what
  it depends on and unblocks.
- **1. User Narrative** tells what today's state costs a role on the team or
  a user, from the delta's `Cost of leaving it:` lines and the scan's
  facts, and what that same moment looks like at the target. Roles, not
  invented names.
- **2. Philosophy and Key Principles** states each target as the delta words
  it, with its decision ID and the delta's `Why:`. Do not reword a target
  into something easier.
- **3. Domain Model** is the domain the code serves, from the scan's domain
  item, limited to the part this package touches. For a package that is
  purely structural, define the terms the spec relies on (module, layer,
  port, as this codebase uses them) and mark the other subsections
  `N/A: <reason>`.
- **8. Schema and Implementation** holds the design as ordered steps that
  each leave the gate passing, with real modules, files and types and the
  count of places each step touches. Each structural choice is a
  `Decision:` with its reason or a `Fork:`.
- **9. Alerting, Observability, and Success Metrics** says how a regression
  from the target would be noticed (the rule in the gate, the test), and
  holds the **Validation** list (below). A success metric is stated only
  where the delta's cost names something measurable; otherwise
  `N/A: <reason>`.
- **10. Gotchas and Constraints** holds the transition: what exists side by
  side while the work is in progress, when the old form is deleted, how
  existing data and consumers move over, what pins behaviour while the code
  moves, how each step is undone, and what cannot be undone.

### Validation

Section 9 of each spec ends with a numbered **Validation** list: the
observable facts that show the spec's targets are met. The `ladder` skill
takes its acceptance criteria from them.

- At least one per decision the spec closes, naming the decision ID.
- Stated as what a reader could observe: a rule in a tool's configuration
  with an empty exception list, a count from a search that is zero, a test
  that exists and passes, a file or symbol that is gone. Not "cleaner", not
  "refactored".
- One item says behaviour is unchanged, and how that is known (the tests
  that pin it), unless changing behaviour is the point.
- The last item of every spec is the same: `architecture-scan` is rerun, and
  `architecture-delta` updated against it gives the verdict `met` for each
  decision the spec closes.

## Continuing or updating

With an existing `architecture-delta.initiative.md`:

- **Briefs from an earlier version.** An earlier version of this skill wrote
  short briefs: files whose frontmatter says `kind: request-for-spec` and
  `initiative: architecture-delta`. They are not specs. Say how many there
  are and ask once whether to replace them. On yes, rewrite the initiative
  in the current layout with those packages `planned`, and write the full
  spec over each brief that has no `owner:`, keeping its stem. A brief with
  an `owner:` has been taken up by someone: leave it, mark its package
  `started`, and report it.
- **Continuing.** Packages in the state `planned` have no spec yet. Say how
  many there are and write them (step 5 onward). Specs with a `Fork:` left
  open are offered again in step 6.
- **Updating against a newer delta.** A decision that was in a package and
  is now `met` moves from "Coverage" to "Closed" with the date. A package
  whose decisions are all closed is marked `done`; one that has a
  `<stem>.ladder.md` beside its spec is marked `started`.
- A new gap is proposed for a package that is not `started`, or for a new
  package. Ask as in step 2, showing only what changed.
- Never rewrite a spec whose package is `started`. Report the new gap or
  the changed target in the summary instead.
- A spec that is not `started` may have been edited by a person since this
  skill wrote it. When its decisions' targets changed, show the engineer
  what would change in it and ask before rewriting.

## Finishing

Done means every package the engineer asked to have written is `open` or
further, each fork has been offered to the engineer once, the check passes,
and the engineer has the report. Packages left `planned` at the engineer's
request are named in the report. Do not write
ladders, open tickets or start implementing unless asked.
