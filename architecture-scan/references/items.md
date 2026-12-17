# The 27 items

Item numbers are fixed: claim IDs (`A<item>.<n>`) depend on them. Each item
says what to **record** (facts only), where to **look**, and what to **leave
for the delta** (the judgement a reader will want, which this scan does not
make). Sources: **C** code, **R** repository artefacts (git history, CI,
infrastructure files, docs), **P** people. `inventory.sh` and `git-stats.sh`
output files are named in `code font`.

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
   codebase? (items 1, 24)
6. How long is the system expected to live, and is any part being replaced
   or retired? (items 1, 26)
7. Where does it run in production, and where is the infrastructure defined
   if not in this repository? (items 2, 16)
8. Who is on call, and are there runbooks or an incident process? Have
   backups been restored in a test? (item 16)
9. Is there a written threat model or a security review? (item 15)
10. Which architecture decisions were made on purpose, and where are they
    written down? (item 25)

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

## 2. Deployables and runtime topology (C, R)

**Record:** one row per thing that runs or ships (server, worker, job, CLI,
client app, published library): entry point, packaging (container, binary,
package, function), where it runs, and its runtime connections to other
deployables, stores, queues and outside services. The deployment shape in
plain words (one process, several services, etc.).
**Look:** `entrypoints.txt`; Dockerfiles, compose files, Procfiles,
serverless/Kubernetes/Helm files (`signals.txt` runtime); manifest `bin` and
start scripts; CI jobs that publish; client construction and connection
config in code.
**Method:** trace each entry point to the module it starts. Declared in an
infrastructure file and seen in code is `observed`; one of the two is
`inferred`. Something configured but never used in code (or the reverse) is
recorded as two claims.
**Leave for the delta:** whether the shape matches the scale and the team.

## 3. Tech stack, toolchain and developer experience (R)

**Record:** languages with their share of lines; frameworks and major
libraries with pinned versions; runtime versions; package manager and build
tool; how versions are pinned (lockfiles, toolchain files); the documented
local setup steps and their count; documented or CI-recorded build and test
durations; how dependencies are upgraded (bot config, policy doc).
**Look:** `loc-by-ext.txt`, `signals.txt` (manifests, lockfiles, quality),
toolchain files (`.nvmrc`, `rust-toolchain`, `.tool-versions`, `flake.nix`),
README setup section, Renovate/Dependabot config.
**Leave for the delta:** whether the stack suits the team; whether setup is
too slow.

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
partitioning, sharding and replication as configured; transaction
boundaries and what happens on partial failure; migration tooling and how
migrations run on deploy; caches with their keys, lifetimes and
invalidation; retention, archival, deletion, soft delete, audit history;
tenant isolation mechanism; how IDs are generated; handling of time zones,
currency and encoding; analytics and reporting paths and whether they read
the transactional store; where input is validated before it is stored.
**Look:** `signals.txt` (data), ORM models, query builders, repository
classes, connection config, the write path from item 8.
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
checks, logging calls, i18n: the mechanism, and the count of places that use
it versus places that do it another way. For errors: how expected and
unexpected failures are represented (exceptions, result types, error codes),
where they are caught, what the user sees.
**Look:** middleware, base classes, decorators, shared helpers; then search
for the alternatives (raw `try`/`catch`, ad hoc checks) to count the
exceptions.
**Leave for the delta:** whether the variation matters.

## 13. Configuration and composition (C, R)

**Record:** where configuration comes from (files, environment, a service)
and where it is read; the environments that exist and what differs between
them; where objects and services are wired together (composition root,
container, module-level singletons); extension points (plugins, hooks,
strategy interfaces); the feature-flag mechanism and the flags present;
global mutable state.
**Look:** config modules, `.env.example` (never `.env`), bootstrap code from
item 2, environment-specific files.
**Leave for the delta:** environment parity; whether more injection is
needed.

## 14. Runtime behaviour (C, P)

**Record:** timeouts, retries, backoff and circuit breakers per outbound
call type, with their values; behaviour when a dependency is down;
backpressure and load-shedding mechanisms; the concurrency model (threads,
async, actors, processes) and the shared state it touches; locks,
distributed locks and reliance on clocks; where state lives and whether
instances are stateless; background jobs, schedules and long-running
workflows; health checks and shutdown handling; resource limits and pool
sizes; scaling configuration (autoscaling rules, replicas); multi-region
setup.
**Look:** HTTP/DB client construction, job and scheduler definitions,
signal handlers, deployment manifests, the failure path from item 8.
**Leave for the delta:** the first bottleneck; whether the failure handling
is enough.

## 15. Security and privacy (C, R, P)

**Record:** every point where outside input enters (routes, uploads,
webhooks, message consumers, CLI arguments, deserialization) and the
validation at each; the authentication mechanism; where authorization is
decided, with the count of handlers that have no check; session handling;
how secrets are stored, supplied and rotated; encryption in transit and at
rest as configured; network exposure of each deployable; dependency
scanning, SBOM and build-integrity steps in CI; abuse controls; stores and
fields holding personal data, with deletion and consent mechanisms; audit
and security logging; existence of a threat model, `SECURITY.md` and an
incident-response document.
**Look:** auth middleware, route tables, IAM and network files, CI security
jobs, `signals.txt` (docs).
**Method:** this is a record of mechanisms, not a penetration test. Do not
probe running systems. Do not print a secret if one is found in the tree:
record its path and line only.
**Leave for the delta:** whether the controls are sufficient.

## 16. Observability and operations (C, R, P)

**Record:** logging library, format and levels; metrics and where they are
emitted; tracing; alert definitions; log retention as configured;
infrastructure-as-code coverage (which resources are defined in files); how
a deploy happens and how a rollback happens; release strategy (canary,
blue/green, flags); backup configuration and whether a restore has been
tested; runbooks, on-call and postmortem practice; admin and support
tooling; cost monitoring.
**Look:** logger setup, instrumentation calls, dashboards and alert files,
`signals.txt` (runtime, ci), ops docs.
**Leave for the delta:** gaps in what can be seen or recovered.

## 17. Testing and quality gates (C, R)

**Record:** the test tiers present with file counts and the directories
they cover; the test-to-source ratio per module; whether core logic is
tested without infrastructure (cite examples of each kind); use of fakes,
mocks and real dependencies; contract, performance, security and
failure-injection tests; fixtures and test data management; quarantined,
skipped and retried tests; static analysis, linters and type checking with
their strictness settings; coverage and mutation thresholds; what must pass
before merge; the review rules (required approvals, `CODEOWNERS`).
**Look:** `signals.txt` (tests, quality), test config, CI required checks,
branch-protection docs.
**Leave for the delta:** whether the frequent changes are cheap to make and
safe.

## 18. Build, CI and delivery (R)

**Record:** each pipeline, its triggers and its stages; recorded durations
if the repository states them; caching; the artefacts produced and where
they are published; the path from merge to production, with manual steps;
the branching and release workflow; versioning scheme.
**Look:** `signals.txt` (ci), release scripts, `CHANGELOG`, contributor
docs.
**Leave for the delta:** whether CI is too slow or delivery too manual.

## 19. Code-level design (C, sampled)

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

## 20. Frontend architecture (C, conditional)

Applies when the repository ships a browser, mobile or desktop UI.
**Record:** state-management approach; rendering strategy (server, client,
static, hybrid) and routing; bundle configuration and recorded sizes;
offline behaviour and sync; accessibility tooling and tests; localization
mechanism; supported browsers and devices as configured; design system and
shared components, with counts of shared versus one-off.
**Look:** framework config, router, store setup, build config,
browserslist.

## 21. AI and ML components (C, conditional)

Applies when the code calls a model or trains one.
**Record:** models used and fallbacks; where prompts live and how they are
versioned; context assembly; evaluation suites and when they run; output
validation, guardrails and human-review points; per-call cost and latency
tracking; tracing of chain or agent steps; what data is sent to third-party
models.
**Look:** SDK imports, prompt files, eval directories.

## 22. Product and business plumbing (C, conditional)

Applies when the code holds billing, entitlements, analytics or tenant
lifecycle.
**Record:** billing, metering, plans and entitlement checks and where they
are enforced; product analytics and experiment mechanisms; tenant onboarding
and offboarding paths; support and admin workflows in code.

## 23. Code health (C, R)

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

## 24. Ownership and knowledge concentration (R, P)

**Record:** `CODEOWNERS` coverage (which paths have owners, which do not);
per top-level module, the number of authors in the window and the share of
changes made by the most active one, from `authors-by-dir.txt`; modules with
one author; how team boundaries map to modules, if the owner said.
**Method:** record counts and shares. Do not name individuals in
`architecture.md` unless the owner asks.
**Leave for the delta:** whether the concentration is a problem.

## 25. Decisions, and docs versus code (R, P)

**Record:** the decision records, specs and architecture documents that
exist, with dates; for each claim those documents make about structure, the
matching claim ID from this scan and whether they agree; decisions the owner
named that are written nowhere; whether contributor or agent guidance exists
(`CONTRIBUTING`, `AGENTS.md`, `CLAUDE.md`) and what it covers.
**Look:** `signals.txt` (docs), `docs/adr`, `specs/`, wiki links.

## 26. Cost and evolution (P, C)

**Record:** counts that describe moving parts (deployables, stores, queues,
languages, frameworks, build systems); components built in-house where a
named off-the-shelf equivalent is also a dependency; vendor-specific
services in use (from item 11); migrations in progress (two implementations
of one thing with one marked old); deprecation markers and their age;
stated infrastructure cost and any stated plan to retire parts.
**Leave for the delta:** whether each part earns its keep; the target state.

## 27. Guidance for agents and contributors (C, R)

**Record:** only what exists: the documents that tell a contributor where
new code goes, which commands to run and what never to do; for each
instruction that names a path or command, whether it resolves at this
commit.
**Leave for the delta:** writing or correcting that guidance.
