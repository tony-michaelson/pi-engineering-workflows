# The 23 items

Item numbers are fixed: claim IDs (`D<item>.<n>`) depend on them. Each item
says what to **record** (facts only), where to **look**, and what to **leave
for the delta**. Sources: **R** repository files and git history, **H** the
hosting or CI provider, read through its API with permission, **P** people.
`inventory.sh` writes `signals.txt`, `workflow-lines.txt`, `actions.txt`,
`refs.txt` and `default-branch-history.txt`; `github-facts.sh` writes the
`github-*.json` files and `github-status.txt`.

A fact nobody can read and nobody answered is an `unknown` claim plus an
open question. It is never estimated.

## Questions for the owner

Ask once, in one message. Drop any the inventory already answers.

1. Where does each deployable run in production (provider, account or
   project, region)? Is the infrastructure defined in this repository or
   somewhere else? (items 1, 3)
2. Which environments exist, what is each for, and which hold real user
   data? (item 2)
3. What does each long-lived branch mean to you: development, staging,
   production? (item 4)
4. What is the intended path of a change from a developer's branch to
   production? Is anything on that path done by hand? (items 10, 11)
5. Who may merge to the default branch, who may deploy to production, and
   who can bypass the rules? Roles and counts, not names. (items 5, 22)
6. For mobile: are the test and production apps separate apps with their own
   identifiers and store listings? Which testing channels are used, and who
   submits builds to the stores? (item 12)
7. Where are secrets kept, who can read them, and when were they last
   rotated? (item 13)
8. What is backed up, how often, and when was a restore last tested?
   (item 15)
9. What alerts a person, and where does the alert go? Is there an on-call
   rota, runbooks, an incident process, postmortems? (items 17, 18)
10. What does the infrastructure cost per month, and who watches it?
    (item 21)
11. Is there anything only one person knows how to do? (item 22)

## 1. Hosting and runtime platform (R, H, P)

**Record:** for each deployable: where it runs (provider, service, account
or project, region), how it is packaged (image, bundle, function, binary),
the base images and runtime versions, the registry or bucket artefacts are
published to, and the public addresses it is reached at.
**Look:** `signals.txt` (containers, orchestration, hosting), deploy jobs
in workflows, `github-deployments.json`.
**Leave for the delta:** whether the platform fits the system.

## 2. Environments (R, H, P)

**Record:** every environment (local, preview, development, staging,
production, per-app-store), what it is for, how it is created (by hand, by
code, per pull request), what differs between it and production (config,
scale, data, third-party accounts), whether it holds real user data or
copies of it, and GitHub Environments with their protection rules (required
reviewers, wait timers, allowed branches).
**Look:** `github-environments.json`, environment-specific config files,
workflow `environment:` lines in `workflow-lines.txt`.
**Leave for the delta:** parity; whether the set of environments is right.

## 3. Infrastructure as code (R, P)

**Record:** the tool; which resources are defined in files and which the
owner says were made by hand; where state is stored and locked; how changes
are applied (pipeline, a person's machine); modules and their sources and
pinning; drift detection.
**Look:** `signals.txt` (iac), plan and apply jobs in workflows.
**Leave for the delta:** coverage gaps.

## 4. Branch model (R, H, P)

**Record:** the default branch; every long-lived branch, with its last
commit date; **what each branch means**, decided by what deploys from it
(cite the workflow trigger), next to what the owner says it means; whether a
branch named `main` or `master` exists and whether it is the default;
whether work lands through feature branches, with the naming pattern seen;
the count of remote branches and how many have had no commit in 90 days.
**Look:** `refs.txt`, `github-repo.json`, `github-branches.json`,
`workflow-lines.txt` (branch triggers).
**Method:** a branch's meaning is an `observed` claim only when a deploy
trigger or environment rule shows it; the name alone is `inferred`.
**Leave for the delta:** whether the model suits the release flow.

## 5. Merge rules as configured (H)

**Record,** for the default branch and each long-lived branch: whether a
pull request is required; approvals required and whether stale approvals are
dismissed; code-owner review; required status checks by name, and whether
the branch must be up to date; the merge methods the repository allows
(merge commit, squash, rebase) and whether linear history is required;
merge queue; signed commits; force-push and deletion blocks; who can bypass
(roles, apps, administrators); auto-merge and automatic branch deletion.
**Look:** `github-rules-<branch>.json` (the rules in force, readable
without admin rights), `github-rulesets.json`, `github-protection.json`,
`github-repo.json`.
**Method:** rulesets and classic branch protection can both apply; record
both. A refused call is `unknown`, not "no rule".
**Leave for the delta:** whether the rules are strict enough.

## 6. Merge practice as observed (H, R)

**Record,** over the most recent merged pull requests (state the count and
date range): the share merged by each method; the share with at least one
approval; the share whose checks were passing on the pull request's last commit, and on the
resulting commit on the target branch; median and 90th
percentile time from open to merge; target branches; the share opened by
bots; and, on the default branch's history, the count of commits with no
associated pull request (direct pushes) in the window.
**Look:** `github-pulls.json`, `github-direct-pushes.json`,
`default-branch-history.txt`.
**Method:** the merge method is derived (two parents is a merge commit; a
single-parent commit whose subject ends `(#<n>)` is a squash; anything else
is recorded as "rebase or other"). Say so in the claim.
**Leave for the delta:** the gap between item 5 and this item.

## 7. CI pipelines as defined (R)

**Record:** each pipeline: file, triggers (events, branches, paths, tags,
schedules, manual), jobs and their order, runners (hosted, self-hosted,
size), caching, matrix, artefacts produced, concurrency and cancellation
settings, timeouts, and reusable workflows or shared actions it calls.
**Look:** `signals.txt` (ci), `workflow-lines.txt`.
**Leave for the delta:** whether the pipelines are well shaped.

## 8. CI live state (H)

**Record,** per workflow over the most recent runs (state the count and
date range): runs, pass rate, median and 90th percentile duration, the
share that needed a re-run attempt, the latest conclusion on the default
branch and the date of the last passing run; the jobs that fail most; queue
or wait time where the provider reports it.
**Look:** `github-runs-summary.json`, `github-runs.json`.
**Method:** durations are wall time from start to last update. A run with
`run_attempt` above 1 counts as re-run.
**Leave for the delta:** flakiness and speed verdicts.

## 9. Quality gates (R, H)

**Record:** what must pass before a merge and before a deploy: tests by
tier, lint, type check, coverage and mutation thresholds with their values,
security scans, build; for each, whether it is a **required** check (item
5), runs but is advisory, or runs only locally; checks that are allowed to
fail (`continue-on-error`, `|| true`); the review rules that also gate.
**Look:** workflows, required checks from item 5, test and coverage
config.
**Leave for the delta:** whether the gate is sufficient.

## 10. Deploy mechanics and branch-to-environment mapping (R, H, P)

**Record:** a table: trigger (branch push, tag, release, manual dispatch,
schedule) → pipeline → environment; who or what may start each; the deploy
method (push image, sync bucket, platform git integration, script) and
strategy (in place, rolling, blue/green, canary); how database migrations
run relative to the deploy; health verification after deploy; how a rollback
is done and whether it has a pipeline; manual steps.
**Look:** deploy jobs, `github-deployments.json`, deploy scripts and docs.
**Leave for the delta:** safety of the deploy path.

## 11. Release flow (R, H, P)

**Record:** the promotion path in order (for example feature branch →
`main` → staging → production → app stores), with how each step is
triggered (pull request, merge, tag, manual dispatch, store submission) and
who may trigger it; versioning scheme and where the version is set; tags
and releases with their cadence; changelog and release notes; the hotfix
path; release freezes or windows; what the last three releases actually did,
step by step.
**Look:** `github-releases.json`, `refs.txt` (tags), release workflows,
changeset or release tooling config, the trace from step 5 of the workflow.
**Leave for the delta:** whether the flow is as simple and safe as it could
be.

## 12. Mobile and store distribution (R, P, conditional)

Applies when the repository builds an iOS or Android app.
**Record:** the application identifiers (iOS bundle IDs, Android
application IDs) per build variant, flavour or scheme, and which
environment's backend each variant talks to; **whether test and production
are separate apps** (different identifiers and store listings) or one app
with tracks; app names and icons per variant; testing channels (TestFlight
internal and external, Play internal, closed and open tracks, ad hoc,
Firebase App Distribution); how builds are made and signed (local, CI, a
build service) and where signing material is kept; build and version
numbering; over-the-air update channels and which builds read which
channel; who submits to review and how a release is rolled out (phased,
staged percentage); the path from a merge to a build a tester can install.
**Look:** `signals.txt` (mobile): `app.json`, `app.config.*`, `eas.json`,
Fastlane files, Gradle `productFlavors` and `applicationId`, Xcode schemes
and `.xcconfig`, `Info.plist`.
**Method:** store-console facts are `stated`. Identifiers read from the
repository are `observed`.
**Leave for the delta:** whether test and production are separated clearly
enough.

## 13. Configuration and secrets delivery (R, H, P)

**Record:** where secrets and configuration are stored (provider secret
store, repository or environment secrets, a vault, files); how they reach
each environment, the build and the app; the count of repository,
environment and organisation secrets and variables, by name; long-lived
cloud keys versus short-lived federation (OIDC); who can read them; rotation
practice and last rotation; secrets found committed (path and line only);
the feature-flag service and who can change a flag in production.
**Look:** `github-secrets.json` (names only), `secrets.` references in
`workflow-lines.txt`, `signals.txt` (secrets-present-not-read).
**Leave for the delta:** exposure and rotation verdicts.

## 14. Infrastructure and pipeline security (R, H, P)

**Record:** network exposure of each deployable and store (public,
private, allowed sources); access roles for people and for services, and
their breadth; encryption settings in transit and at rest; workflow token
permissions (`permissions:` blocks, default setting); third-party actions
and whether each is pinned to a commit SHA, a tag or a branch; workflows
triggered by forks or `pull_request_target`; self-hosted runner exposure;
dependency, image and secret scanning and whether push protection is on;
open security alerts by severity (counts); SBOM and build provenance;
repository visibility and collaborator roles (counts); two-factor
enforcement.
**Look:** `actions.txt`, `workflow-lines.txt`, `github-repo.json`
(security settings), `github-alerts.json`, `github-collaborators.json`,
infrastructure files.
**Method:** a record of settings, not a penetration test. Probe nothing.
**Leave for the delta:** whether the controls are sufficient.

## 15. Data operations (R, H, P)

**Record:** for each store: managed or self-run, version, size class,
replication and failover; backups (what, how often, where kept, retention)
and the date a restore was last tested; how schema migrations are executed
(by the pipeline, at app start, by hand) and by which identity; who can
reach production data and how; whether production data is copied to other
environments and how it is masked.
**Look:** infrastructure files, migration jobs in workflows, ops docs.
**Leave for the delta:** recovery objectives against what is in place.

## 16. Scaling and capacity (R, H, P)

**Record:** instance counts and sizes; autoscaling rules and limits;
resource requests and limits; regions and failover between them; rate
limits and quotas at the edge; load tests that exist and when last run;
known capacity ceilings the owner names.
**Look:** infrastructure and orchestration files, platform config.
**Leave for the delta:** the first bottleneck.

## 17. Observability (R, H, P)

**Record:** where logs, metrics and traces are sent and how long each is
kept; error tracking; uptime and synthetic checks; dashboards that exist;
alert rules with their conditions and where each alert is delivered; SLOs
that are measured; release and deploy markers.
**Look:** `signals.txt` (observability), agent and exporter config, alert
rule files.
**Not here:** the logging and metrics calls inside the code are
`architecture-scan`'s (its item 16).
**Leave for the delta:** whether a production failure would be seen and by
whom.

## 18. Incidents and operations practice (P, R)

**Record:** on-call arrangement; runbooks that exist and what they cover;
the incident process; postmortems kept; admin and support tooling; routine
manual operations and how often they are done.
**Look:** `signals.txt` (ops-docs).
**Leave for the delta:** gaps in readiness.

## 19. Developer environment (R)

**Record:** the documented steps from clone to a running system, counted;
what they need installed and whether versions are pinned; dev containers or
equivalent; services a developer needs running and how they are provided;
whether local checks are the same commands CI runs; documented or
CI-recorded build and test durations; pre-commit hooks.
**Look:** README and contributor docs, `signals.txt` (dev-env), package
scripts.
**Leave for the delta:** whether setup is too slow or drifts from CI.

## 20. Dependency and platform upgrades (R, H)

**Record:** the automation that proposes upgrades and its schedule and
grouping; open upgrade pull requests and their age; how base images and
runtimes are updated; runtime and platform versions against their published
end-of-support dates where the repository states them.
**Look:** `signals.txt` (upgrades), `github-pulls.json` (bot share).
**Method:** do not query package registries unless network access for that
was granted.
**Leave for the delta:** upgrade debt.

## 21. Cost (P, H)

**Record:** stated monthly cost by provider or service; budgets and cost
alerts; resource tagging for cost; CI minutes used where the provider
reports it; who reviews the bill.
**Leave for the delta:** whether each cost earns its keep.

## 22. Access and knowledge concentration (H, P)

**Record:** counts by role of who can administer the repository, merge to
the default branch, deploy to production, access production data, change
DNS and submit to the stores; break-glass access; operations the owner says
only one person can do; the share of deploys and store submissions started
by the most active person.
**Look:** `github-collaborators.json`, environment reviewers, run actors
(counts only).
**Leave for the delta:** single points of failure among people.

## 23. Documentation versus reality (R, P)

**Record:** the documents that describe branching, merging, releasing,
deploying and operating; for each instruction that names a branch, command,
workflow or environment, the matching claim ID from this scan and whether
they agree; whether contributor or agent guidance covers how to ship.
**Look:** `signals.txt` (ops-docs), README, `CONTRIBUTING`, `AGENTS.md`,
`CLAUDE.md`.
**Leave for the delta:** correcting the documents.
