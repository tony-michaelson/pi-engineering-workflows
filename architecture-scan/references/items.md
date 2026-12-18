# The 26 items

Item numbers are fixed: claim IDs (`A<item>.<n>`) depend on them. Each item
says what to **record** (facts only), where to **look**, and what to **leave
for the delta** (the judgement a reader will want, which this scan does not
make). Sources: **C** code, **R** repository artefacts (git history, CI,
infrastructure files, docs), **P** people. `inventory.sh` and `git-stats.sh`
output files are named in `code font`.

This scan covers the architecture of the code. Hosting, packaging,
environments, CI, delivery, monitoring and operations are scanned by the
separate `devops-scan`; where an item borders on them it says **Not here**.

A fact nobody can read from the repository and nobody answered is an
`unknown` claim plus an open question. It is never estimated.

## Questions for the owner

Ask once, in one message, before reading code. Drop any the repository
already answers.

1. Who uses this system, and what are the two or three things they must be
   able to do? (item 1)
2. What is it deliberately not meant to do? (item 1)
3. Are there numeric targets: latency, throughput, availability, data
   volume, growth? Any SLA or SLO? (items 1, 14)
4. Which regulations or data-residency rules apply? (items 1, 15)
5. How many people work on it, and is the team organised around parts of the
   codebase? (items 1, 23)
6. How long is the system expected to live, and is any part being replaced
   or retired? (items 1, 25)
7. Is there a written threat model or a security review? (item 15)
8. Which architecture decisions were made on purpose, and where are they
   written down? (item 24)

## 1. Purpose, users, requirements and constraints (P, R)

**Record:** what the system does in two or three sentences; user types and
their critical journeys; stated non-goals; written assumptions; numeric
quality targets and SLAs/SLOs; regulatory regime and data residency; team
size, deadlines and existing systems it must fit; expected lifetime; the
repository's licence and any licence constraints stated.
**Look:** README, docs, manifest descriptions, `LICENSE*`, route and command
names, CLI help text, UI copy, test names. `signals.txt` (docs).
**Method:** write the purpose from entry points and behaviour first
(`observed`), then compare with the README (`stated`). Where they differ,
record both.
**Leave for the delta:** whether the architecture fits these requirements.

## 2. Deployables and entry points (C, R)

**Record:** one row per thing that runs or ships (server, worker, job, CLI,
client app, published library): its entry point, the module it starts, and
the runtime connections the code makes to other deployables, stores, queues
and outside services. The shape in plain words (one process, several
services, a library plus a CLI, etc.).
**Look:** `entrypoints.txt`; manifest `bin` and start scripts; Dockerfile
`CMD` lines and compose service names (`signals.txt` runtime), read only to
find what starts; client construction and connection config in code.
**Method:** trace each entry point to the module it starts. A connection
needs a citation of the code that opens it. A client that is constructed but
never called, or a consumer with no producer in the repository, is recorded
as it is.
**Not here:** packaging, hosting and where each deployable runs are
`devops-scan`'s.
**Leave for the delta:** whether the split into deployables matches the
module boundaries and the requirements.

## 3. Tech stack (R)

**Record:** languages with their share of lines; frameworks and major
libraries with pinned versions; runtime versions; package manager and build
tool; how versions are pinned (lockfiles, toolchain files).
**Look:** `loc-by-ext.txt`, `signals.txt` (manifests, lockfiles, quality),
toolchain files (`.nvmrc`, `rust-toolchain`, `.tool-versions`, `flake.nix`),
manifests.
**Not here:** local setup, build durations and upgrade automation are
`devops-scan`'s.
**Leave for the delta:** whether the stack suits the system and the team.

## 4. Repository map (C, R)

**Record:** each top-level directory and each package with a one-line
responsibility; mono or multi repository and the workspace mechanism;
package visibility rules (what may import what, as declared); where
generated code lives and what generates it; code no entry point reaches.
**Look:** `dirs.txt`, `loc-by-dir.txt`, workspace manifests, `signals.txt`
(generated), export maps and `internal/` conventions.
**Method:** an "unreached" claim needs the search that showed no importer
and no entry point.
**Leave for the delta:** whether the layout should change; whether to delete
unreached code.

## 5. Module boundaries and dependency graph (C)

**Record:** the modules (packages, services, top-level namespaces) and the
real import edges between them, as a diagram and an edge list with counts;
every cycle; fan-in and fan-out per module; shared libraries and how they
are versioned; from history, the sets of modules that change together.
**Look:** import statements (count them with a search per module pair, or
read the output of a dependency tool's config if the repository has one; do
not run it), `churn.txt`.
**Method:** measure, do not read it off the documentation. For large
repositories count edges at package level, not file level.
**Leave for the delta:** coupling and cohesion verdicts; which edges should
not exist.

## 6. Architectural style and layering (C)

**Record:** the style the code follows or names (layered, hexagonal,
event-driven, CQRS, MVC, none evident); the layers and the direction
dependencies run between them; each boundary rule and how it is held: a
tool in CI (`enforced`, cite the rule), a written convention (`documented`),
or neither; every import that crosses a stated rule; where business logic
sits relative to I/O, framework and UI code, with examples.
**Look:** lint and dependency-rule configs, architecture docs, the edge list
from item 5, two or three central use cases read end to end.
**Leave for the delta:** whether the style fits; whether crossings are
defects.

## 7. Domain model (C, P)

**Record:** the core entities and their relations (a diagram helps); the
terms the code uses and any two names for one thing; bounded contexts if
visible; for each entity, the module and store that is its source of truth,
and which other modules write it; lifecycles and state machines; invariants
the code enforces and where.
**Look:** type and schema definitions, migrations, model directories,
validation code, glossary or domain docs.
**Leave for the delta:** whether contexts are cut in the right place.

## 8. Key flows traced end to end (C)

**Record:** three to five flows, each as numbered steps from trigger to
final effect, every step cited: the flow the system exists for, one write
path that changes stored state, one path crossing a process or service
boundary, one failure path (what happens when a dependency errors or times
out). For each step: the module, whether the call is synchronous, and what
is read or written.
**Look:** start at a route, command or event handler from item 2 and follow
calls. Tests of the flow often show the intended sequence.
**Method:** do this before items 9 to 16 and file what each trace shows
under those items. If a step cannot be followed (dynamic dispatch,
reflection, a queue with no visible consumer), record where the trail ends.

## 9. Data (C, R)

**Record:** each store (database, cache, blob store, search index, queue
used as storage) and what it holds; the schema's location and owner module;
main access patterns and the indexes present; queries issued inside loops;
partition or shard keys the code depends on; transaction boundaries and
what happens on partial failure; the migration tool and how schema changes
are written (reversible, data backfills); caches with their keys, lifetimes and
invalidation; retention, archival, deletion, soft delete, audit history;
tenant isolation mechanism; how IDs are generated; handling of time zones,
currency and encoding; analytics and reporting paths and whether they read
the transactional store; where input is validated before it is stored.
**Look:** `signals.txt` (data), ORM models, query builders, repository
classes, connection config, the write path from item 8.
**Not here:** replication, backups, restores and how migrations are run on
deploy are `devops-scan`'s.
**Leave for the delta:** whether each store fits its access pattern.

## 10. Interfaces and contracts (C)

**Record:** each interface the system exposes or consumes (HTTP, RPC,
events, CLI, library API): style, where its schema is defined and whether it
is machine-readable; versioning and deprecation mechanism; the error model;
pagination and filtering conventions; rate limits and quotas; which calls
are synchronous and which go through queues or events; ordering, delivery
guarantee and dead-letter handling per queue or topic; idempotency keys and
retry behaviour; webhooks sent or received; serialization formats; contract
tests.
**Look:** route tables, OpenAPI/protobuf/GraphQL/JSON Schema files, event
catalogues, client SDKs, middleware.
**Leave for the delta:** consistency of API design; whether async is
justified.

## 11. Third-party integrations (C, P)

**Record:** every outside service and significant library the code calls
(payments, auth, email, cloud APIs, model providers); for each, the modules
that call it directly and whether those calls go through an interface the
repository owns; how its credentials are supplied; how tests stand in for
it; vendor-specific features in use.
**Look:** manifests, SDK imports (search by package name), HTTP client base
URLs, `.env.example`.
**Leave for the delta:** lock-in and portability; whether to wrap.

## 12. Cross-cutting concerns (C)

**Record:** for each of error handling, input validation, authorization
checks, i18n: the mechanism, and the count of places that use
it versus places that do it another way. For errors: how expected and
unexpected failures are represented (exceptions, result types, error codes),
where they are caught, what the user sees.
**Look:** middleware, base classes, decorators, shared helpers; then search
for the alternatives (raw `try`/`catch`, ad hoc checks) to count the
exceptions.
**Leave for the delta:** whether the variation matters.

## 13. Configuration and composition (C, R)

**Record:** where configuration comes from (files, environment, a service)
and where it is read; code that branches on the environment name; where objects and services are wired together (composition root,
container, module-level singletons); extension points (plugins, hooks,
strategy interfaces); the feature-flag mechanism and the flags present;
global mutable state.
**Look:** config modules, `.env.example` (never `.env`), bootstrap code from
item 2, environment-specific files.
**Not here:** the environments themselves, their parity and how secrets
reach them are `devops-scan`'s.
**Leave for the delta:** whether wiring and configuration are in the right
place.

## 14. Runtime behaviour in code (C, P)

**Record:** timeouts, retries, backoff and circuit breakers per outbound
call type, with their values; behaviour when a dependency is down;
backpressure and load-shedding mechanisms; the concurrency model (threads,
async, actors, processes) and the shared state it touches; locks,
distributed locks and reliance on clocks; where state lives and whether
instances are stateless; background jobs, schedules and long-running
workflows; health-check endpoints and shutdown handling; pool sizes and limits set
in code; assumptions the code makes about running as one instance (in-memory
caches, local files, in-process schedulers).
**Look:** HTTP/DB client construction, job and scheduler definitions,
signal handlers, the failure path from item 8.
**Not here:** autoscaling, replica counts, resource limits set by the
platform and multi-region setup are `devops-scan`'s.
**Leave for the delta:** the first bottleneck; whether the failure handling
is enough.

## 15. Application security and privacy (C, P)

**Record:** every point where outside input enters (routes, uploads,
webhooks, message consumers, CLI arguments, deserialization) and the
validation at each; the authentication mechanism; where authorization is
decided, with the count of handlers that have no check; session handling;
how the code obtains secrets (environment, a client, a file) and anywhere a
secret is logged or returned; encryption and hashing done in code, with the
algorithms; output encoding and query construction (templating, string-built
SQL, shell calls with input); abuse controls in code; stores and fields
holding personal data, with deletion and consent mechanisms; audit and
security logging; existence of a threat model and `SECURITY.md`.
**Look:** auth middleware, route tables, validation schemas, crypto calls,
`signals.txt` (docs).
**Method:** this is a record of mechanisms, not a penetration test. Do not
probe running systems. Do not print a secret if one is found in the tree:
record its path and line only.
**Not here:** network exposure, access roles, encryption settings of
platforms, secret storage and rotation, and supply-chain steps in CI are
`devops-scan`'s.
**Leave for the delta:** whether the controls are sufficient.

## 16. Instrumentation (C)

**Record:** the logging library, format and levels, and what is logged at
each boundary (request in, call out, job start and end, error); fields that
carry personal data or secrets into logs; metrics emitted, with their names
and where; tracing spans and how context is passed across calls and queues;
correlation or request IDs; the count of modules that use the shared
mechanism versus those that log another way (`print`, `console.log`).
**Look:** logger setup, instrumentation calls, middleware, the flows from
item 8.
**Not here:** where logs, metrics and traces go, dashboards, alerts and
retention are `devops-scan`'s.
**Leave for the delta:** whether a failure in each key flow could be
diagnosed from what is emitted.

## 17. Test design (C, R)

**Record:** the test tiers present with file counts and the directories
they cover; the test-to-source ratio per module; whether core logic is
tested without infrastructure (cite examples of each kind); use of fakes,
mocks and real dependencies; contract, performance, security and
failure-injection tests; fixtures and test data management; quarantined,
skipped and retried tests; static analysis, linters and type checking with
their strictness settings.
**Look:** `signals.txt` (tests, quality), test config.
**Not here:** what CI runs, thresholds enforced as merge gates and review
rules are `devops-scan`'s.
**Leave for the delta:** whether the frequent changes are cheap to make and
safe.

## 18. Code-level design (C, sampled)

**Record, as counts and examples from the sampled modules:** inheritance
depth and use versus composition; interface sizes and implementers that stub
methods; whether dependencies are constructed inside or passed in; where
side effects happen relative to business logic; mutable shared state and
globals; how illegal states are prevented by types (sum types, branded
types) or checked at run time; the 20 largest files, longest functions and
deepest nesting; parameter counts over five; duplicated blocks found; long
call chains through object graphs; abstractions with a single
implementation.
**Look:** `largest-files.txt`, `hotspots.txt`, the central modules from
item 5.
**Method:** sample as SKILL.md describes and state the sample. These are
measurements. Do not write "violates single responsibility"; write what the
file does.
**Leave for the delta:** SOLID, functional-practice and general design
verdicts, each tied to a real cost.

## 19. Frontend architecture (C, conditional)

Applies when the repository ships a browser, mobile or desktop UI.
**Record:** state-management approach; rendering strategy (server, client,
static, hybrid) and routing; bundle configuration and recorded sizes;
offline behaviour and sync; accessibility tooling and tests; localization
mechanism; supported browsers and devices as configured; design system and
shared components, with counts of shared versus one-off.
**Look:** framework config, router, store setup, build config,
browserslist.

## 20. AI and ML components (C, conditional)

Applies when the code calls a model or trains one.
**Record:** models used and fallbacks; where prompts live and how they are
versioned; context assembly; evaluation suites and when they run; output
validation, guardrails and human-review points; per-call cost and latency
tracking; tracing of chain or agent steps; what data is sent to third-party
models.
**Look:** SDK imports, prompt files, eval directories.

## 21. Product and business plumbing (C, conditional)

Applies when the code holds billing, entitlements, analytics or tenant
lifecycle.
**Record:** billing, metering, plans and entitlement checks and where they
are enforced; product analytics and experiment mechanisms; tenant onboarding
and offboarding paths; support and admin workflows in code.

## 22. Code health (C, R)

**Record:** the top hotspots (change frequency times size) and the files
with the most bug-fix commits, from `hotspots.txt` and `fix-churn.txt`;
commit activity over time; dependency versions against their latest major,
where the repository states it, and dependencies with no release named in
lockfile metadata; dependency licences declared; counts of `TODO`, `FIXME`,
`HACK` and `deprecated` markers by module; tracked debt documents; every
case found of one job done two ways (two HTTP clients, two date libraries,
two error styles), with the count of each; components with a single
instance and no failover configured.
**Look:** `git-stats.sh` output, manifests, a marker search.
**Method:** do not query package registries unless the developer allows
network access; without it, record declared versions only.
**Leave for the delta:** what counts as debt and what to do first.

## 23. Ownership and knowledge concentration (R, P)

**Record:** `CODEOWNERS` coverage (which paths have owners, which do not);
per top-level module, the number of authors in the window and the share of
changes made by the most active one, from `authors-by-dir.txt`; modules with
one author; how team boundaries map to modules, if the owner said.
**Method:** record counts and shares. Do not name individuals in
`architecture.md` unless the owner asks.
**Leave for the delta:** whether the concentration is a problem.

## 24. Decisions, and docs versus code (R, P)

**Record:** the decision records, specs and architecture documents that
exist, with dates; for each claim those documents make about structure, the
matching claim ID from this scan and whether they agree; decisions the owner
named that are written nowhere; whether contributor or agent guidance exists
(`CONTRIBUTING`, `AGENTS.md`, `CLAUDE.md`) and what it covers.
**Look:** `signals.txt` (docs), `docs/adr`, `specs/`, wiki links.

## 25. Cost and evolution (P, C)

**Record:** counts that describe moving parts (deployables, stores, queues,
languages, frameworks, build systems); components built in-house where a
named off-the-shelf equivalent is also a dependency; vendor-specific
services in use (from item 11); migrations in progress (two implementations
of one thing with one marked old); deprecation markers and their age;
stated infrastructure cost and any stated plan to retire parts.
**Leave for the delta:** whether each part earns its keep; the target state.

## 26. Guidance for agents and contributors (C, R)

**Record:** only what exists: the documents that tell a contributor where
new code goes, which commands to run and what never to do; for each
instruction that names a path or command, whether it resolves at this
commit.
**Leave for the delta:** writing or correcting that guidance.
