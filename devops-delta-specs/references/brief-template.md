---
kind: request-for-spec
requester: <login of the engineer who ran devops-delta-specs>
initiative: devops-delta
---

# <The outcome, as a state that will be true: "Every change reaches main through a pull request with the gate required">

Size: small | spec
Priority: now | next | later
Closes: DT5.1, DT5.3, DT6.1
Depends on: <stem of another brief, or none>
Unblocks: <stems, or none>

Written by `devops-delta-specs` from `devops-delta.md` (scan commit
<7-character SHA>). The targets are the engineer's decisions. The approach is
a proposal. Claim this brief by adding `owner:` to the frontmatter. A brief
of size `spec` then goes through the spec skill, which replaces this body
and removes `kind:`.

## Problem

<What is true today and what it costs, from the delta's `As-is:` and `Cost of
leaving it:` lines. Every fact carries its scan claim ID, e.g. [D5.2].>

## Target

<One line per decision this package closes: its ID and the target as the
delta states it. Do not reword a target into something easier.>

- DT5.1: ...
- DT5.3: ...

## Scope

In: <what this package changes>.
Out: <what a reader might expect here and will not get, each with the reason
or the brief that covers it>.

## Approach

<Ordered steps. After each step a change can still be shipped. Name the
real files, rules, branches and environments. Mark a step that cannot be
undone. Mark a step that needs administrator rights or access the scan did
not have.>

1. ...
2. ...

Fork: <a choice the delta did not make> — <option A and its cost>; <option B
and its cost>.

## Transition and rollback

<What runs side by side while this is in progress, when the old path is
removed, who could be locked out or blocked and how that is avoided, and how
each step is undone.>

## Acceptance criteria

1. <Observable and true or false; names the decision it proves.> (DT5.1)
2. ...
3. `devops-scan` is rerun and `devops-delta`, updated against it, gives the
   verdict `met` for DT5.1, DT5.3 and DT6.1.

## Open questions

<What must be answered before or during the work, each with who or what can
answer it. Write "None." rather than leaving this empty.>
