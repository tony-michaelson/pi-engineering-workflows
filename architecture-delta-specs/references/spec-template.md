---
initiative: architecture-delta
---

# <The outcome, as a state that will be true: "The gate rejects any import of another package's internal files">

Closes: AT5.1, AT5.2, AT5.4
Priority: now | next | later
Depends on: <stem of another spec, or none>
Unblocks: <stems, or none>

Written by `architecture-delta-specs` from `architecture-delta.md` (scan commit
<7-character SHA>). The targets are the engineer's decisions in that file.
Facts marked `[A5.4]` are claims of `architecture.md`; facts with a `path:line`
were read from the code at that commit.

## 1. User Narrative

<A specific moment in which today's state costs someone, and the same moment
once the target holds. Take the role and the situation from the delta's
`Cost of leaving it:` lines, its "Context" and the scan: "A developer adding
a field to the order form changes `orders/model.ts` and the build of the
billing package fails, because billing imports that file directly [A5.4]."
Roles, not invented names. If the delta and scan record no such cost, write
what they do record and add an `Open question:` for the missing part.>

## 2. Philosophy and Key Principles

<One principle per decision this spec closes: the target as the delta states
it, its ID, and the delta's `Why:`. Then any ordering principle that shapes
this work (rule then burn-down, new beside old). Each is a statement of
fact, with what follows from it.>

- AT5.1: ...
- AT5.2: ...

## 3. Domain Model

<The part of the domain this package touches, from the scan's domain item:
ubiquitous language (each term, its meaning, what it is not), entities,
value objects, aggregates, relationships, invariants, lifecycles, domain
events. For purely structural work, define the terms this spec relies on as
this codebase uses them and mark each other subsection `N/A: <reason>`.>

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

<What this code calls and what calls it, with counts from the scan or your
own search. Which modules, deployables and consumers the change reaches, and
which must never come to depend on it. Any dependency on a devops gap (a
rule added to the gate).>

## 7. APIs and Contracts

<The interfaces this spec adds, changes or removes, and the cross-cutting
rule it establishes, stated once: the public interface of a module, the
error type every handler returns, the port a dependency sits behind. Who may
call what. `N/A: <reason>` only when no interface or rule changes.>

## 8. Schema and Implementation

<The design. Each structural choice is marked:>

Decision: <what is chosen> — <why>.

Fork: <a choice inside one step> — <option A and its cost>; <option B and
its cost>. Recommended: <A or B, and why>.

<Then the ordered steps. After each step the gate passes and the system can
be released. Name the real modules, files and types. Give the count of
places each step touches. Mark a step that changes stored data or a
published interface.>

1. ...
2. ...

## 9. Alerting, Observability, and Success Metrics

### Failure detection

<How a regression from the target would be noticed: the rule in the gate,
the test that fails, the log or alert. What a silent failure would look
like.>

### Success metrics

<The objective, the metric that stands for it, baseline, target, source,
soak period and who checks back, only where the delta's cost names something
measurable. Otherwise `N/A: <reason>`.>

### Validation

1. <Observable and true or false; names the decision it proves.> (AT5.1)
2. <Behaviour is unchanged, shown by ...>
3. `architecture-scan` is rerun and `architecture-delta`, updated against
   it, gives the verdict `met` for AT5.1, AT5.2 and AT5.4.

## 10. Gotchas and Constraints

<The transition: what exists side by side while this is in progress and when
the old form is deleted, how existing data and consumers move over, what
pins behaviour while the code moves, how each step is undone, and what
cannot be undone. Then the traps: what looks right and is wrong here, what
must hold for the design to work.>

Open question: <what is not known> — Owner: <the role that can answer it>.
