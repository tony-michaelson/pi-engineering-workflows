---
initiative: devops-delta
---

# <The outcome, as a state that will be true: "Every change reaches main through a pull request with the gate required">

Closes: DT5.1, DT5.3, DT6.1
Priority: now | next | later
Depends on: <stem of another spec, or none>
Unblocks: <stems, or none>

Written by `devops-delta-specs` from `devops-delta.md` (scan commit
<7-character SHA>). The targets are the engineer's decisions in that file.
Facts marked `[D5.2]` are claims of `devops.md`; facts with a `path:line`
were read from the repository's files at that commit.

## 1. User Narrative

<A specific moment in which today's state costs someone, and the same moment
once the target holds. Take the role and the situation from the delta's
`Cost of leaving it:` lines, its "Context" and the scan: "A developer pushes a fix
straight to `main` on a Friday; the gate fails after the push, and the next
deploy ships the broken commit, because nothing requires the gate before a
change lands [D5.2]."
Roles, not invented names. If the delta and scan record no such cost, write
what they do record and add an `Open question:` for the missing part.>

## 2. Philosophy and Key Principles

<One principle per decision this spec closes: the target as the delta states
it, its ID, and the delta's `Why:`. Then any ordering principle that shapes
this work (add before remove, access before lock). Each is a statement of
fact, with what follows from it.>

- DT5.1: ...
- DT5.3: ...

## 3. Domain Model

<The delivery world this package touches, as this team uses the words:
ubiquitous language (branch, environment, release, gate, artefact: each
term, its meaning here, what it is not), the things with identity (an
environment, a release, an app listing), their relationships, the lifecycle
of a change from commit to production, and the invariants that must hold
("what runs in production was built once and passed the gate"). Mark a
subsection that does not apply `N/A: <reason>`.>

## 4. Scope & Boundaries

Owns: <what this spec changes>.
Does not own: <what a reader might expect here and will not get, each with
the reason or the spec that covers it>.

## 5. Key Concepts

<The non-obvious ideas a reader needs before the design makes sense: why the
target is shaped as it is, the distinction that is easy to get wrong. A
choice that blocks the design is written here:>

Fork: <a choice the delta did not make> — <option A and its cost>; <option B
and its cost>. Recommended: <A or B, and why>.

## 6. Integration Points

<What this change touches outside the repository's code: the hosting
provider's settings, workflows, environments, stores, credentials, and the
people and automation that push, review, merge and deploy. Which of them
must keep working at every step, and which need rights the scan did not
have.>

## 7. APIs and Contracts

<The contract contributors and automation work to once this is done,
stated once: what a branch means, how a change reaches it, which checks are
required, who may bypass, what triggers a deploy, how a release is named.
Who may do what. `N/A: <reason>` only when no rule or trigger changes.>

## 8. Schema and Implementation

<The design. Each structural choice is marked:>

Decision: <what is chosen> — <why>.

Fork: <a choice inside one step> — <option A and its cost>; <option B and
its cost>. Recommended: <A or B, and why>.

<Then the ordered steps. After each step a change can still be shipped.
Name the real files, rules, branches, settings and environments, with the
value each setting takes. Mark a step that cannot be undone. Mark a step
that needs administrator rights or access the scan did not have.>

1. ...
2. ...

## 9. Alerting, Observability, and Success Metrics

### Failure detection

<How a slide back from the target would be noticed: a setting changed, a
check no longer required, a deploy from the wrong place. What a silent
failure would look like, and what would catch it (a rescan, an audit log, an
alert).>

### Success metrics

<The objective, the metric that stands for it, baseline, target, source,
soak period and who checks back, only where the delta's cost names something
measurable. Otherwise `N/A: <reason>`.>

### Validation

1. <Observable and true or false; names the decision it proves.> (DT5.1)
2. <A number over time names the window it is measured over.>
3. `devops-scan` is rerun and `devops-delta`, updated against
   it, gives the verdict `met` for DT5.1, DT5.3 and DT6.1.

## 10. Gotchas and Constraints

<The transition: what runs side by side while this is in progress and when
the old path is removed, who could be locked out or blocked and how that is
avoided, how each step is undone, and what cannot be undone. Then the
traps: what looks right and is wrong here, what must hold for the design to
work.>

Open question: <what is not known> — Owner: <the role that can answer it>.
