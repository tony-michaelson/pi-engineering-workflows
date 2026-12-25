---
kind: request-for-spec
requester: <login of the engineer who ran architecture-delta-specs>
initiative: architecture-delta
---

# <The outcome, as a state that will be true: "The gate rejects any import of another package's internal files">

Size: small | spec
Priority: now | next | later
Closes: AT5.1, AT5.2, AT5.4
Depends on: <stem of another brief, or none>
Unblocks: <stems, or none>

Written by `architecture-delta-specs` from `architecture-delta.md` (scan commit
<7-character SHA>). The targets are the engineer's decisions. The approach is
a proposal. Claim this brief by adding `owner:` to the frontmatter. A brief
of size `spec` then goes through the spec skill, which replaces this body
and removes `kind:`.

## Problem

<What is true today and what it costs, from the delta's `As-is:` and `Cost of
leaving it:` lines. Every fact carries its scan claim ID, e.g. [A5.4].>

## Target

<One line per decision this package closes: its ID and the target as the
delta states it. Do not reword a target into something easier.>

- AT5.1: ...
- AT5.2: ...

## Scope

In: <what this package changes>.
Out: <what a reader might expect here and will not get, each with the reason
or the brief that covers it>.

## Approach

<Ordered steps. After each step the gate passes and the system can be
released. Name the real modules, files and types. Give the count of places
each step touches, from the scan or your own search. Mark a step that
changes stored data or a published interface.>

1. ...
2. ...

Fork: <a choice the delta did not make> — <option A and its cost>; <option B
and its cost>.

## Transition and rollback

<What exists side by side while this is in progress and when the old form is
deleted, how existing data and consumers move over, what pins behaviour
while the code moves, and how each step is undone.>

## Acceptance criteria

1. <Observable and true or false; names the decision it proves.> (AT5.1)
2. ...
3. `architecture-scan` is rerun and `architecture-delta`, updated against
   it, gives the verdict `met` for AT5.1, AT5.2 and AT5.4.

## Open questions

<What must be answered before or during the work, each with who or what can
answer it. Write "None." rather than leaving this empty.>
