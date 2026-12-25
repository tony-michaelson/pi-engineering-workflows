---
name: architecture-delta
description: Decide, with the engineer, what the right architecture is for a codebase, and record the gap between that target and today in architecture-delta.md. Requires an architecture.md written by architecture-scan. Goes through the scan's 26 items one at a time; for each decision it shows the as-is facts, recommends a target from best practice and the current state, and asks the engineer to accept it, pick another answer or give their own. Load when asked for an architecture delta, target architecture, gap analysis, architecture assessment or improvement plan for a repository's code. It decides and records; it changes no code, it leaves hosting, CI and delivery to devops-delta, and it does not write the specs for closing the gaps.
---

# Architecture delta

`architecture-scan` recorded how the code is built today. This skill decides, **with the engineer who runs it**, what the target
is, and records the difference. Its output, `architecture-delta.md`, holds for each
of the scan's 26 items: the decisions taken, the as-is facts they are judged
against, and whether there is a gap. `architecture-delta-specs` turns the gaps into specs.

The engineer decides. You recommend, with a reason, and make it cheap to
accept the recommendation and move on.

Bundled files. Resolve their paths relative to this skill's directory, not
the repository being worked on:

- [`references/decisions.md`](references/decisions.md): the decisions for each item, each with the
  recommended target and when another answer fits better.
- [`references/template.md`](references/template.md): the skeleton of `architecture-delta.md`.
- [`scripts/check-delta.py`](scripts/check-delta.py): checks the finished file against the scan.

## Before you start

1. **Find the scan.** Look for `architecture.md` (root, then `docs/`) with a
   `Commit:` header. If there is none, stop and say that `architecture-scan` must
   run first. Do not gather the facts yourself and do not work from a
   hand-written document.
2. **Check it is usable.** Run the scan's own checker if `architecture-scan`
   is installed. If it reports problems, show them and stop: a scan that
   fails its own check is repaired by `architecture-scan`, not worked around
   here. Then compare the scan's `Commit:` with `HEAD`: count the commits
   since and list the top-level modules they touched. If it is behind, tell
   the engineer what changed and ask whether to refresh the scan first or to
   proceed. Their call.
3. **Find an earlier delta.** `architecture-delta.md` is written in the same
   directory as the scan. If one is already there, this run is a
   **continuation or update** (below). Never start over on top of one.

## Ground rules

- **Facts come from the scan only.** The one exception is the context
  answers of workflow step 1, which are recorded under "Context" as the
  engineer's. Every as-is statement names the scan's
  claim IDs (`A5.2`). If a fact you need is `unknown`, `not examined` or
  absent, the decision is still taken, and its verdict is `cannot judge`.
  If the scan looks wrong, say so and suggest a scan update; do not edit
  `architecture.md` and do not quietly re-read the code to fill it in.
- **Change nothing.** No code, configuration or document is changed, apart
  from writing `architecture-delta.md`. Do not commit, push or open a pull
  request unless asked.
- **A decision is the engineer's.** Never record a decision as taken that the
  engineer did not make. Only an explicit reply decides: `ok`, a chosen
  option, an answer in their own words, or `accept the rest`. An empty
  reply, an unanswered prompt or a cancelled selection leaves the decision
  `pending`.
- **A gap names its cost.** A difference between today and the target is a
  gap only with a sentence on what leaving it costs, resting on scan claims
  where it can. "Best practice says so" is not a cost.
- **Code architecture only.** Hosting, environments, CI, delivery and
  operations are decided in `devops-delta`. Where a decision here depends on
  one there, say so in its `Why:` line.
- **No names of people.** Roles and counts, as in the scan.

## Forming a recommendation

For each decision in `references/decisions.md`, in this order:

1. Start from the catalogue's recommended target.
2. Apply its "otherwise" conditions against the context answers and the
   scan. If one holds, recommend that answer instead and say which condition
   held.
3. Stay consistent with decisions already taken in this session. A later
   recommendation follows from earlier answers even where the catalogue's
   default would differ.
4. Weigh the current state. Where today's practice is a workable answer and
   the scan shows no cost from it, recommend keeping it and say so. Recommend
   a change only when you can name what today's state costs.
5. Make it concrete for this repository: real module, package and type
   names and counts from the scan, not the catalogue's generic wording.

When the facts a decision rests on are `unknown` or `not examined` in the
scan, recommend the catalogue's target and say that today's state is not
known.

A decision that does not apply (no user interface, no model calls, one deployable) is
recorded `n/a` with the claim that shows it, without asking. You may add a
decision the catalogue lacks when the scan shows something that needs one;
give it the next free number in its item.

## Workflow

1. **Context.** The right target depends on what the system is for, who
   works on it and how long it must live. Read them from the scan's items 1
   and 25. Ask, in one prompt, only for what is `unknown` there and not
   answered in an existing `devops-delta.md`: team size, whether there are
   paying users, expected lifetime, and any compliance regime. In the same
   prompt ask the engineer's role, for the `Decided by:` header.
2. **Explain the session** in a few lines: the number of items and
   decisions, that progress is saved after every item, and the shortcuts:
   accept everything shown, `later` to defer, `accept the rest` to take
   every remaining recommendation, `stop` to end and resume another time.
   Ask whether to cover all items or a named subset.
3. **One item at a time, in order.** For each item:
   a. Read the item's section of the scan and its entry in
      `references/decisions.md`.
   b. Show a brief: two to four lines of as-is facts with claim IDs.
   c. For each decision show the question, the recommendation with a
      one-line reason, and the other answers. Where today's state differs
      from the recommendation and is a workable choice, "keep as is" is one
      of the answers.
   d. Ask (next section). At most four decisions in one prompt; an item with
      more takes as many prompts as that needs.
   e. Write the item's section to `architecture-delta.md` straight away, with the
      verdict for each decision and, for a gap, a proposed priority, and
      update the "Progress" table. Then move on. Do not replay what was just
      decided.
4. **Order the gaps.** When the items are done, list every gap with its
   proposed priority: `now` (it is costing something today, or another gap
   cannot be closed until it is), `next` (worth closing once the `now` gaps
   are done), `later` (closed only when the code or setting it concerns is
   being changed anyway). Put gaps that others depend on first. Show the
   list once and ask the engineer to accept or reorder it. Write the agreed
   order to "Gaps in order", correct each decision's `Priority:` line to
   match, and write the "Summary".
5. **Verify.** Run `check-delta.py <architecture-delta.md> --scan <architecture.md>`,
   fix what it reports, rerun until clean. Then report: where the file is,
   the counts (decided, deferred, pending; met, gap, cannot judge), the
   `now` gaps, and which scan unknowns would have to be settled to judge the
   rest.

## Asking

The aim is one short action to accept, and no retyping to change one answer.

**With a structured question tool** (a tool that shows selectable options,
such as `AskUserQuestion`): one question per decision, up to four questions
in a call. The header is the decision ID. The first option is the
recommendation, labelled "(Recommended)", its description carrying the reason
and what would change. Then the other answers, including "Keep as is" when it
applies. Leave room for the tool's free-text choice: that is how the engineer
gives an answer of their own. The engineer defers a decision by typing `later` there; record
`deferred`, with what they said about when to revisit, or "not stated".

**Without one**, print the item like this and wait:

```
Item 5 of 26 · Module boundaries and dependency graph
As is: 9 packages; `billing` and `orders` import each other (14 and 6
imports); 31 files import `orders/internal/*` from outside [A5.2, A5.4, A5.7].

AT5.1 Public interface per module
  a) (recommended) each package exports through its index file only; the 31
     deep imports go. They are why `orders` cannot change shape [A22.3].
  b) Keep deep imports as today
AT5.2 ...

Reply `ok` to accept every recommendation. To change one: `5.1 b`,
`5.2: <your own answer>`, `5.3 later`.
```

In both cases: `ok`, `yes` or `y` accepts every recommendation shown. If the engineer asks a question or pushes back, answer
it, adjust the recommendation if they are right, and ask again; do not record
anything until they choose. If they say `accept the rest`, take the
recommendation for every remaining decision without prompting, mark each
"accepted in bulk" in its `Why:` line, and still show the gap list at the
end. A decision whose recommendation depends on something only the engineer
knows (the catalogue says "confirm with the engineer" or "name the winner"
and the scan does not settle it) is not accepted in bulk: ask it.

## Recording a decision

Each decision is a line with a permanent ID and a tag, followed by indented
detail lines:

```
- AT5.2 [accepted] No import cycles between packages.
  Why: recommendation accepted.
  As-is: `billing` and `orders` import each other, 14 and 6 imports [A5.4]
  Verdict: gap
  Gap: one of the two directions between `billing` and `orders` has to go.
  Cost of leaving it: the two packages changed together in 38 of 52 commits and cannot be tested apart [A5.9, A17.3]
  Priority: next
```

- **Tag**, exactly one of: `accepted` (the recommendation, including a
  recommendation to keep today's state), `chosen` (another listed answer,
  including "keep as is" when that was not the recommendation), `custom`
  (the engineer's own answer, in their words), `deferred` (followed by a
  `Revisit:` line saying when, or what is needed first), `n/a` (the text
  after the tag gives the reason and the scan claim that shows it),
  `pending` (not asked, not answered, or in an item left out of this
  session).
- The text after the tag states the **target** as a fact about the future
  repository, specific enough to tell later whether it has been met.
- `Why:` is the engineer's reason when they gave one.
- `As-is:` restates the relevant scan facts with their claim IDs.
- `Verdict:` is `met`, `gap` or `cannot judge` (say which unknown blocks it).
  A `gap` also carries `Gap:` (what differs, not how to build the fix),
  `Cost of leaving it:` and `Priority:`.
- IDs are permanent: never renumber, never reuse.

## Continuing or updating

With an existing `architecture-delta.md`:

- **Same scan commit**: continue. Ask only the `pending` and `deferred`
  decisions, unless the engineer asks to revisit others.
- **Newer scan**: keep every decision. Recompute `As-is:` and `Verdict:` for
  each against the new scan, replacing any claim ID the new scan retired,
  and report what moved (gaps closed, gaps opened,
  verdicts now judgeable). Offer to revisit a decision only when the facts it
  rested on changed. Set `Previous scan commit:`.
- A decision the engineer changes keeps its ID; add `Was:` with the old
  target and the date.

## Finishing

The file is done when the check passes and no decision is `pending`, or the
engineer chose to stop with some pending. Do not write specs, tickets or
implementation steps here, and do not start closing gaps: say that `architecture-delta-specs`
turns the gaps into specs.
