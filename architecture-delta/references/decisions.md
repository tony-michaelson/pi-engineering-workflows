# The decisions, by item

Item numbers are those of `architecture-scan`. Each decision has a permanent
ID (`AT<item>.<n>`), the **recommended** target, and under **Otherwise** the
other reasonable answers with the condition under which each becomes the
recommendation. "*Otherwise:* none" means the catalogue lists no alternative; the engineer
may still keep today's state or give an answer of their own. The
recommendation is a starting point: SKILL.md ("Forming a
recommendation") says how the scan and earlier answers change it.

The defaults assume a product team of one to twenty engineers and a system
meant to live for years. They favour code that is cheap to change over code
that is ready for scale it does not have. "Solo" means one engineer.

Read the scan's claims for the item, and for the items named in brackets
after a decision, before recommending. The answers to AT1.2 (quality
priorities) weigh on every later recommendation.

## 1. Purpose, users, requirements and constraints

**AT1.1 Written purpose.** One page in the repository states what the
system is for, who uses it, the two or three journeys that must work, and
what it deliberately does not do. *Otherwise:* none.

**AT1.2 Quality priorities.** The three qualities that win when two
conflict, in order. Recommend from the scan: for most products, ease of
change, then correctness of the core journeys, then security. *Otherwise:*
performance, availability, cost or time to market in the top three, when
the engineer says the business depends on it. This decision records a
choice that later ones cite: its verdict is `met`.

**AT1.3 Numeric targets.** Numbers exist for the core journeys only:
response time, availability, and the load to design for. Nothing else needs
a number until it hurts. *Otherwise:* targets for every interface, when a
contract or SLA lists them.

**AT1.4 Design horizon.** The design carries ten times today's load and
data without restructuring. Beyond that is not designed for.
*Otherwise:* a named larger figure, when growth is contracted or the launch
is expected to be sudden.

## 2. Deployables and entry points

**AT2.1 How many deployables.** As few as will do: one modular application,
plus a worker when there is background work. A part becomes its own
deployable only when it must scale separately, run on a different runtime,
sit behind a different security boundary, or be released by a different
team. *Otherwise:* keep the existing split, when each deployable passes one
of those tests; merge those that do not.

**AT2.2 Thin entry points.** A route, command, job or event handler parses
its input, calls one application function and formats the result. It holds
no business rule. *Otherwise:* none.

**AT2.3 Code shared between deployables.** Through a shared package in the
repository, never by copying. Deployables do not reach into each other's
stores. *Otherwise:* none.

## 3. Tech stack

**AT3.1 One of each.** One language and one main framework per tier, one
package manager, one build tool. *Otherwise:* a second language, for a part
whose problem the first cannot reasonably solve (numerical work, a native
module); the reason is written down.

**AT3.2 Supported and maintained.** Every runtime, framework and major
library is on a supported version and has had a release in the last year.
*Otherwise:* none.

**AT3.3 Changing the stack.** Keep the current stack unless the scan shows
it costing something. A new technology enters by a written decision that
names what it replaces. *Otherwise:* none.

## 4. Repository map

**AT4.1 Top-level layout.** Organised by feature or domain area first, with
technical layers inside each. A newcomer can find where a feature lives from
the directory names. *Otherwise:* by technical layer first, when the
codebase is small (roughly under 10,000 lines) and has one domain area.

**AT4.2 One repository.** Things that change together live in one
repository with a workspace mechanism. *Otherwise:* separate repositories,
for parts with separate teams, release cycles and access rules.

**AT4.3 Unreached code.** Deleted. History keeps it. *Otherwise:* none.

**AT4.4 Generated code.** In marked directories, never edited by hand,
excluded from lint and coverage, and a check fails when it is out of date
with its source. *Otherwise:* none.

## 5. Module boundaries and dependency graph

**AT5.1 Public interface per module.** Each module exposes one entry point;
other modules import only that, never its internal files.
*Otherwise:* none.

**AT5.2 No cycles.** The module graph has no import cycles.
*Otherwise:* none.

**AT5.3 Direction.** Dependencies point from the edges (user interface,
transport, storage, third parties) toward the domain, and from specific
features toward shared foundations. Nothing in the domain imports from the
edges. *Otherwise:* none. [6]

**AT5.4 Enforced by a tool.** The rules of AT5.1 to AT5.3 are checked in
the gate by a dependency-rule tool for the language, not held by convention
or review. A legitimate exception is written into the tool's configuration
with a reason. *Otherwise:* none.

## 6. Architectural style and layering

**AT6.1 The style, named.** Ports and adapters in four layers: domain
(pure rules), application (use cases), adapters (storage, network, third
parties), entry points. It is written down in one paragraph that the
guidance for contributors points at. *Otherwise:* a plain three-layer
arrangement (handlers, services, data access), when the system is mostly
forms over data with few rules of its own; event-driven or CQRS, only where
the scan shows the read and write shapes or the timing really differ.

**AT6.2 A pure domain.** Business rules do no I/O and import no framework,
database or transport code. They take values and return values.
*Otherwise:* none, under ports and adapters; not applicable under the
three-layer style.

**AT6.3 Ports for I/O.** Everything outside the process (database, network,
file system, clock, randomness) is reached through an interface that the
application layer owns and an adapter implements. *Otherwise:* direct use
of the database library in the application layer, under the three-layer
style.

**AT6.4 Existing crossings.** Each import the scan found crossing a layer
rule is either removed or recorded as an allowed exception with a reason.
None is left undecided. *Otherwise:* none.

## 7. Domain model

**AT7.1 One language.** A glossary lists the domain terms, and code,
schema, interface and user-visible text use the same word for the same
thing. Where the scan found two names for one thing, name the winner.
*Otherwise:* none.

**AT7.2 Contexts.** Where one word means two things in two parts of the
system, there are two types and an explicit translation between them, not
one shared type stretched over both. *Otherwise:* one model for the whole
system, when the scan shows no such word.

**AT7.3 Invariants live in the model.** A rule that must always hold is
enforced where the type is constructed or changed, so that an invalid value
cannot exist. Callers, handlers and the user interface do not re-check it.
*Otherwise:* none.

**AT7.4 One writer per entity.** Each entity has one module that is its
source of truth and the only writer of its store. Others ask that module.
*Otherwise:* none. [9]

**AT7.5 Explicit state machines.** An entity with a lifecycle has its
states and allowed transitions in one place, as a type or table, not spread
across conditionals. *Otherwise:* none.

## 8. Key flows traced end to end

**AT8.1 The key flows, named.** Confirm with the engineer which three to
five flows are the ones that must never break. Start from the flows the
scan traced. This decision records a choice: its verdict is `met`.

**AT8.2 One use case per flow.** Each key flow runs through one application
function that can be read top to bottom, with one transaction boundary set
there. *Otherwise:* none.

**AT8.3 Defined failure.** For each key flow it is written down, and
tested, what the user sees and what state is left when each dependency in
it fails or times out. *Otherwise:* none. [14]

**AT8.4 Tested end to end.** Each key flow has one end-to-end test through
the real entry point. *Otherwise:* none. [17]

## 9. Data

**AT9.1 Stores.** One primary relational database. Another store (cache,
search index, queue, document store) is added only against a measured need
the primary cannot meet. *Otherwise:* keep an existing extra store, when
the scan shows the access pattern that needs it; a non-relational primary,
when the data really is documents or a stream.

**AT9.2 Schema changes.** Versioned migration files in the repository,
applied in order, each backward compatible with the code release before it.
Data backfills are separate from schema changes. *Otherwise:* none.

**AT9.3 Integrity in the database.** Foreign keys, uniqueness, not-null and
check constraints are declared in the schema, not only in code.
*Otherwise:* none.

**AT9.4 Access through one layer.** Queries live in repository or query
modules per entity. Handlers and domain code contain none. Queries inside
loops are removed. *Otherwise:* none.

**AT9.5 Caches.** A cache exists only with a measured reason, a stated
lifetime and a stated invalidation rule, and its contents can be rebuilt
from the primary store. *Otherwise:* none.

**AT9.6 Reporting.** Analytics and reports read a replica or an export,
not the transactional store's primary. *Otherwise:* the primary, while
volumes are small; recorded with the threshold at which it changes.

**AT9.7 Lifecycle of data.** Retention, deletion and audit history are
defined per entity holding personal or financial data, and implemented.
*Otherwise:* none. [15]

## 10. Interfaces and contracts

**AT10.1 Schema first.** Every interface has a machine-readable schema that
is the source of truth. Types on both sides are generated from it, and
input is validated against it at run time. *Otherwise:* types shared
directly, when both sides are in one repository and one language and
always deploy together.

**AT10.2 One convention per surface.** One error shape, one pagination
scheme, one naming style and one identifier format across the interface.
Where the scan found several, name the winner. *Otherwise:* none.

**AT10.3 Compatibility.** Changes are additive. A breaking change needs a
new version and a deprecation period, and a contract check in the gate
catches accidental ones. *Otherwise:* breaking changes allowed, when every
consumer is in this repository and deploys with the provider.

**AT10.4 Synchronous by default.** A queue or event is used only where the
work must survive a crash, be retried, run later or fan out. Each consumer
is idempotent, and each queue has a dead-letter path that someone watches.
*Otherwise:* none.

**AT10.5 Events are contracts.** Events have schemas, versions and a
catalogue, like any other interface. *Otherwise:* `n/a`, when there are no
events.

## 11. Third-party integrations

**AT11.1 One adapter each.** Each outside service is called from one
module that exposes an interface in the system's own terms. The vendor's
SDK and types do not appear anywhere else. *Otherwise:* none. [6]

**AT11.2 Failure policy.** Each integration has a timeout, a bounded retry
with backoff where the call is safe to repeat, and a decided behaviour when
it is down. *Otherwise:* none. [14]

**AT11.3 Stand-ins for tests.** Each integration has a fake that implements
the adapter's interface. No test calls the real service; recorded responses
or a contract test keep the fake honest. *Otherwise:* none.

**AT11.4 Lock-in.** Accepted for commodity services (auth, payments, email,
storage): wrap them (AT11.1) but do not build for portability.
*Otherwise:* a portable design, for a service whose price or terms could
end the business and for which an exit plan is wanted.

## 12. Cross-cutting concerns

**AT12.1 One error model.** Expected failures are typed values or typed
errors that callers must handle; unexpected ones propagate to one handler
at the entry point, which logs them and returns a generic message. Nothing
is caught and ignored. Where the scan found several styles, name the
winner. *Otherwise:* none.

**AT12.2 Parse at the boundary.** Outside input is parsed once, at the
entry point, into typed values. Inside the boundary, code trusts its types
and does not re-validate. *Otherwise:* none.

**AT12.3 Authorization in one layer.** Decided in the application layer by
one policy module, deny by default. Not in handlers, queries or the user
interface (which may hide controls but does not enforce).
*Otherwise:* none. [15]

**AT12.4 One mechanism per concern.** Each cross-cutting concern has one
implementation, and the places that do it another way are migrated.
*Otherwise:* none.

## 13. Configuration and composition

**AT13.1 Configuration read once.** At start-up, into one typed object,
validated, failing fast with the name of what is missing. Nothing else
reads the environment. Secrets have no default in code. *Otherwise:* none.

**AT13.2 One composition root.** Each deployable wires its dependencies in
one place and passes them in. No service locator, no module-level
singletons holding state, no global mutable state. *Otherwise:* none.

**AT13.3 No environment branches.** Code does not branch on the name of the
environment. Behaviour that differs is a configuration value.
*Otherwise:* none.

**AT13.4 Flags.** Feature flags are declared in one typed registry, each
with an owner and a removal date, and are removed once fully rolled out.
*Otherwise:* `n/a`, when there are none.

## 14. Runtime behaviour in code

**AT14.1 Stateless processes.** No state that matters lives in process
memory or on local disk. Any instance can serve any request, and a second
instance can be started at any time. *Otherwise:* a single-instance design,
stated as such, for a desktop or single-user system.

**AT14.2 Every wait is bounded.** Every outbound call has a timeout; every
retry has a limit and backoff; every list is paginated; every queue, pool
and in-memory collection has a maximum. *Otherwise:* none.

**AT14.3 Idempotent where repeated.** Anything that can run twice (webhook
handlers, queue consumers, jobs, payment and email sends) gives the same
result the second time, by an idempotency key or a uniqueness constraint.
*Otherwise:* none.

**AT14.4 Durable background work.** Background and scheduled work runs
through a durable job system with retries and visibility. No fire-and-forget
calls, in-process timers or schedulers that assume one instance.
*Otherwise:* none.

**AT14.5 Concurrent writes.** Each write path that can race has a chosen
defence: a transaction with the right isolation, an optimistic version
check, or a constraint. *Otherwise:* none.

**AT14.6 Start and stop.** Each process reports readiness only when it can
serve, and on shutdown finishes or hands back its work in progress.
*Otherwise:* none.

## 15. Application security and privacy

**AT15.1 Authentication.** Delegated to a maintained provider or library.
No home-made password storage, token format, session scheme or
cryptography. *Otherwise:* none.

**AT15.2 Every handler is checked.** Every entry point either runs the
authorization policy (AT12.3) or is on an explicit public list. A test
walks the route table and fails on a handler that is neither.
*Otherwise:* none.

**AT15.3 Injection-safe by construction.** Queries are parameterised,
output is encoded by the templating layer, and no shell command, file path
or URL is built from input without an allow-list. *Otherwise:* none.

**AT15.4 Personal data.** Fields holding personal data are listed.
Each has a purpose, is kept out of logs and analytics, and has a deletion
path that works. *Otherwise:* none. [9, 16]

**AT15.5 Tenant isolation.** Enforced in one place in the data layer, so
that a query cannot forget it, and covered by a test that tries to cross
tenants. *Otherwise:* `n/a`, when the system has one tenant.

**AT15.6 Threat model.** A short threat model exists for the key flows and
is revisited when one changes. *Otherwise:* none yet, before launch.

## 16. Instrumentation

**AT16.1 Each key flow can be diagnosed.** For every key flow (AT8.1) the
code emits a structured log line at start and outcome carrying a correlation
ID, a count and duration metric, and a reported error with context on
failure. *Otherwise:* none.

**AT16.2 One logger.** One structured logging mechanism used everywhere;
no `print` or `console.log` in shipped code; log levels have written
meanings; no secret or personal data is logged. *Otherwise:* none.

**AT16.3 Context crosses boundaries.** The correlation or trace context is
passed on every outbound call and through every queue. *Otherwise:* `n/a`,
with one deployable and no queue.

**AT16.4 Audit trail.** Security-relevant and money-relevant actions write
an audit record that says who did what to what, and when.
*Otherwise:* none.

## 17. Test design

**AT17.1 Shape.** Most tests exercise domain and application logic with no
I/O and run in seconds. Each adapter has integration tests against the real
thing (a real database in a container, not a mock of it). A few end-to-end
tests cover the key flows. *Otherwise:* mostly integration tests, when the
system is forms over data with little logic of its own.

**AT17.2 Tests state behaviour.** Tests go through public interfaces and
assert outcomes. Test doubles stand in only for ports (AT6.3), never for
the code's own internals. *Otherwise:* none.

**AT17.3 Deterministic.** No sleeps, no real network, and the clock and
randomness are controlled. A test that fails intermittently is a defect
with an owner, not something to retry. Skipped tests carry a ticket.
*Otherwise:* none.

**AT17.4 Strict static checks.** The compiler or type checker runs at its
strictest setting, and the linter's rules are errors. Escapes (`any`,
unchecked casts, suppressions) are confined to boundary code and each has a
reason. *Otherwise:* none.

**AT17.5 Test data.** Built per test by factories or builders. No shared
fixture database that tests depend on and mutate. *Otherwise:* none.

## 18. Code-level design

**AT18.1 Functional core, imperative shell.** Data is immutable by
default; logic is functions from values to values; side effects happen at
the edges. *Otherwise:* object-oriented design held to SOLID, when the
language and the existing code are built that way; then composition is
preferred to inheritance and inheritance is at most one level deep.

**AT18.2 Dependencies are passed in.** A unit receives what it needs as
parameters. It does not construct its collaborators or reach for globals.
*Otherwise:* none. [13]

**AT18.3 Illegal states cannot be built.** Types rule out invalid
combinations (sum types for alternatives, distinct types for distinct
identifiers and units) rather than checks at run time.
*Otherwise:* run-time checks at construction, in a language without the
means.

**AT18.4 Size limits.** The linter enforces limits on file length,
function length, nesting and parameter count. Propose numbers from the
scan's measurements such that the limits bite on the worst tenth; existing
offenders are listed and brought down, starting with the hotspots.
*Otherwise:* none. [22]

**AT18.5 No speculative abstraction.** An abstraction exists when it has
two real uses. Interfaces with one implementation are removed unless they
are a port (AT6.3). Duplication is tolerated until the third copy.
*Otherwise:* none.

## 19. Frontend architecture

Record every decision `n/a` when the scan's item 19 is `n/a`.

**AT19.1 State.** Server data lives in a query-and-cache library, not in a
hand-written global store. Client state is local to the component that
owns it; a global store holds only what is truly global. *Otherwise:* none.

**AT19.2 Rules out of components.** Components render and forward events.
Business rules live in plain modules that the components call, and are
shared with the backend where the language allows. *Otherwise:* none.

**AT19.3 One typed client.** The interface to the backend is one generated,
typed client (AT10.1). Components do not build requests by hand.
*Otherwise:* none.

**AT19.4 Design system.** One component library with design tokens.
One-off styled components are folded into it or removed. *Otherwise:* none.

**AT19.5 Accessibility.** WCAG 2.1 AA, with automated checks in the gate.
*Otherwise:* none.

**AT19.6 Performance budget.** A bundle-size and load-time budget, checked
in the gate. *Otherwise:* none, for an internal tool.

## 20. AI and ML components

Record every decision `n/a` when the scan's item 20 is `n/a`.

**AT20.1 One adapter.** Model calls go through one module (AT11.1). The
provider and model are configuration, and a fallback is defined.
*Otherwise:* none.

**AT20.2 Prompts are code.** Prompts live in versioned files, reviewed like
code, not as strings spread through handlers. *Otherwise:* none.

**AT20.3 Evaluations.** Each model-backed feature has an evaluation set
that runs before any change to its prompt, model or context assembly.
*Otherwise:* none.

**AT20.4 Output is untrusted.** Model output is parsed against a schema
before use. Actions it triggers pass the same authorization as a user's
(AT12.3), and content from outside is kept apart from instructions.
*Otherwise:* none.

**AT20.5 Bounds and records.** Each call has a timeout, a token limit and
recorded cost and latency. What is sent to a third-party model is listed
and excludes personal data unless decided otherwise (AT15.4).
*Otherwise:* none.

## 21. Product and business plumbing

Record every decision `n/a` when the scan's item 21 is `n/a`.

**AT21.1 Entitlements.** One module answers "may this account do this?",
from plan data, on the server. No plan names in conditionals elsewhere.
*Otherwise:* none.

**AT21.2 Billing.** The payment provider is the source of truth for money.
Local state is updated from its webhooks, idempotently (AT14.3), and can be
rebuilt from it. *Otherwise:* none.

**AT21.3 Product analytics.** Events are sent through one typed module with
a catalogue of events, and carry no personal data beyond a pseudonymous ID.
*Otherwise:* none.

**AT21.4 Tenant lifecycle.** Onboarding and offboarding are coded, tested
paths; offboarding removes or exports the tenant's data (AT9.7).
*Otherwise:* none.

## 22. Code health

**AT22.1 Where to spend.** Refactoring effort goes to the hotspots: the
files that are large, change often and attract bug fixes. Name them from the
scan. Untidy code that nobody changes is left alone. *Otherwise:* none.

**AT22.2 One way to do each job.** For each case the scan found of one job
done two ways, name the one that stays; the other is migrated and removed.
*Otherwise:* none.

**AT22.3 Markers.** A `TODO`, `FIXME` or `HACK` carries a ticket reference.
Those without are resolved or deleted. *Otherwise:* none.

**AT22.4 Dependencies.** No dependency is more than one major version
behind or unmaintained, and licences are on an allowed list.
*Otherwise:* none. [3]

## 23. Ownership and knowledge concentration

**AT23.1 Owners.** Every path has an owner in `CODEOWNERS`.
*Otherwise:* no `CODEOWNERS`, with fewer than four engineers.

**AT23.2 No single-author modules.** Every module on a key flow (AT8.1) or
among the hotspots (AT22.1) has had at least two authors in the last year. Where the scan shows one, a second
person is brought in through review, pairing or a written walkthrough.
*Otherwise:* documented walkthroughs only, when solo.

**AT23.3 Modules follow teams.** Where there is more than one team, module
boundaries match team boundaries, so that most changes need one team.
*Otherwise:* `n/a`, with one team.

## 24. Decisions, and docs versus code

**AT24.1 Decision records.** A decision that adds, removes or replaces a
module, store, interface, deployable or major dependency is a short record
in the repository (`docs/adr/`), one each, with the context and what was rejected.
The decisions taken in this delta are the first entries.
*Otherwise:* none.

**AT24.2 Documents agree with the code.** `architecture.md` from the scan
is the description of the system. A hand-written document that disagrees
with it is corrected or deleted. *Otherwise:* none.

**AT24.3 Spec before structure.** A change that adds a module, a store, an
interface or a deployable starts from a short written spec.
*Otherwise:* none.

## 25. Cost and evolution

**AT25.1 Each moving part earns its place.** For each deployable, store,
queue, language and build system the scan counts, decide: keep, or retire.
A part with no reason on record is a candidate to retire.
*Otherwise:* none. [2, 3, 9]

**AT25.2 Buy the undifferentiated.** In-house code that duplicates a
dependency already present, or a commodity product, is replaced by it.
*Otherwise:* keep the in-house code, when the scan shows it small, rarely
changed and free of bug-fix commits.

**AT25.3 Finish migrations.** Each migration in progress has an owner and
an end date, and is finished or reverted before another starts.
*Otherwise:* none.

**AT25.4 Deprecations expire.** Deprecated code is removed within 90 days
of being marked. *Otherwise:* a longer period, for an interface with
outside consumers (AT10.3).

## 26. Guidance for agents and contributors

**AT26.1 The guidance exists and is short.** `AGENTS.md` (or `CLAUDE.md`)
and `CONTRIBUTING.md` say where new code goes, which commands to run, the
boundary rules of items 5 and 6, and what never to do. They point to
`architecture.md` and this file rather than repeat them.
*Otherwise:* none.

**AT26.2 Rules are enforced, not written.** A rule a tool can check is
checked by a tool in the gate, and the guidance only names the tool. The
guidance carries the rules no tool can check. *Otherwise:* none.

**AT26.3 The guidance stays true.** Every path and command it names
resolves, checked by the scan or a test. *Otherwise:* none.
