# The decisions, by item

Item numbers are those of `devops-scan`. Each decision has a permanent ID
(`DT<item>.<n>`), the **recommended** target, and under **Otherwise** the
other reasonable answers with the condition under which each becomes the
recommendation. "*Otherwise:* none" means the catalogue lists no alternative; the engineer
may still keep today's state or give an answer of their own. The
recommendation is a starting point: SKILL.md ("Forming a
recommendation") says how the scan and earlier answers change it.

The defaults assume a product team of one to twenty engineers shipping a
hosted service, perhaps with a mobile app. "Solo" means one engineer.

Read the scan's claims for the item, and for the items named in brackets
after a decision, before recommending.

## 1. Hosting and runtime platform

**DT1.1 Platform for each deployable.** A managed platform (managed
containers, a PaaS, functions) rather than servers or a cluster the team
runs. Keep the platform in use unless the scan shows it costing something.
*Otherwise:* self-run Kubernetes or VMs, when a platform team exists or a
hard requirement (GPU, on-premises, residency) rules the managed options out.

**DT1.2 Build once.** One immutable artefact per commit (an image tagged
with the commit SHA, or a bundle), built once in CI and promoted unchanged
through every environment. Environment differences come from configuration.
*Otherwise:* a build per environment, only where the platform compiles
configuration in (static sites, mobile apps); then the inputs are pinned so
the builds differ in configuration alone. [10]

**DT1.3 Pinned runtimes.** Runtime versions and base images are pinned
exactly, in one place each, and the same version runs locally, in CI and in
production. *Otherwise:* none.

## 2. Environments

**DT2.1 The set of environments.** Local, staging and production, plus a
preview per pull request where the platform creates one with no
infrastructure of the team's own. No shared,
long-lived "dev" environment. *Otherwise:* local and production only (with
previews), when solo or before launch; an added pre-production environment,
when a compliance regime or a client contract demands sign-off there.

**DT2.2 Parity.** Staging is created from the same code and infrastructure
definitions as production and differs only in size, secrets and third-party
accounts. *Otherwise:* none; a staging that differs in shape is a gap.

**DT2.3 Real data.** Real user data exists in production only. Other
environments hold synthetic data, or copies masked by an automated job.
*Otherwise:* none.

**DT2.4 Production protection.** The production environment accepts deploys
only from the default branch or a release tag, through the pipeline. With two
or more engineers it also needs a reviewer who is not the author.
*Otherwise:* no reviewer, when solo.

## 3. Infrastructure as code

**DT3.1 Coverage.** Everything that would have to be recreated after losing
the account is defined in code: compute, stores, networking, DNS, access
roles. Resources made by hand are imported or listed with a reason.
*Otherwise:* platform configuration kept in the platform's own file
(`fly.toml`, `vercel.json`, `app.yaml`) with no separate tool, when that file
covers everything in use.

**DT3.2 State.** Remote, locked, encrypted and versioned. Never on a
person's machine. *Otherwise:* none.

**DT3.3 How changes are applied.** A plan is shown on the pull request; the
apply runs in the pipeline from the default branch. Nobody applies from a
laptop except in a documented emergency. *Otherwise:* none.

**DT3.4 Drift.** A scheduled plan, at least weekly, reports differences
between the definitions and what is running. *Otherwise:* none, when the
platform file of DT3.1 is the only definition.

## 4. Branch model

**DT4.1 Long-lived branches.** Exactly one: the default branch. Staging and
production are environments that artefacts are promoted through, not
branches. *Otherwise:* default branch plus one `production` branch that a
pull request promotes to, when the platform deploys from git and cannot
promote an artefact; `develop` and release branches (git-flow), only for
software shipped to customers in several supported versions at once.

**DT4.2 What the default branch means.** Always releasable. Every commit on
it has passed the full gate, and it is what staging runs. It is not a
development scratch branch and it is not "whatever is in production".
*Otherwise:* it is production, under continuous deployment (DT10.1).

**DT4.3 What marks production.** A deployment of a tagged artefact: the tag
(or release) is the record of what is in production. *Otherwise:* the head
of the `production` branch, when DT4.1 chose that model.

**DT4.4 Working branches.** Short-lived branches off the default branch, one
per change, named `<type>/<ticket>-<slug>`, merged within two working days
and deleted on merge. Unfinished work merges behind a flag rather than living
on a long branch. Branches with no commit in 90 days are deleted.
*Otherwise:* none.

**DT4.5 Default branch name.** `main`. *Otherwise:* keep the current name,
when renaming would break integrations the scan lists and nothing is gained.

## 5. Merge rules as configured

**DT5.1 Pull request required.** Every long-lived branch accepts changes
only through a pull request. No direct pushes, administrators included.
*Otherwise:* none.

**DT5.2 Approvals.** One approval from someone other than the author, and
approvals are dismissed when new commits arrive. Code owners are required
only on paths where a mistake is expensive (infrastructure, auth, payments,
migrations). *Otherwise:* no approval required, when solo (the pull request
and checks still are); two approvals, under a compliance regime that asks.

**DT5.3 Required checks.** The full gate (DT9.1) is a required status check,
by name, and the branch must be up to date with its target before merging.
*Otherwise:* a merge queue in place of "up to date", once more than about
twenty pull requests merge a day.

**DT5.4 Merge method.** Squash only into the default branch, with linear
history required and the pull request title as the commit subject. A
promotion between two long-lived branches (if DT4.1 kept two) is a merge
commit, never a squash. *Otherwise:* rebase-merge, when the team curates
commits and wants them kept.

**DT5.5 Force-push, deletion and bypass.** Force-pushes and deletion are
blocked on long-lived branches, and nobody is on the bypass list.
*Otherwise:* one break-glass role may bypass, when its use is logged and
reviewed afterwards (DT22.3).

**DT5.6 Housekeeping.** Head branches are deleted automatically on merge,
and auto-merge is allowed. *Otherwise:* none.

## 6. Merge practice as observed

**DT6.1 Practice matches the rules.** In any window: no commit on a
long-lived branch without a pull request, no merge with a failing or missing
required check, no use of bypass outside a recorded emergency.
*Otherwise:* none. [5]

**DT6.2 Size and speed of changes.** The median pull request merges within
one working day of opening, and the 90th percentile within three.
*Otherwise:* a looser target the engineer names, when reviewers are in
other time zones or part-time.

**DT6.3 Bot pull requests.** Dependency updates pass the same gate and
merge automatically when they are patch or minor and the gate is green.
*Otherwise:* reviewed by a person, when the gate is not yet trusted (DT8.2).
[20]

## 7. CI pipelines as defined

**DT7.1 When the gate runs.** On every pull request and on every push to a
long-lived branch. A path filter is used only where the scan's run
durations show what it saves, and never on a required check. *Otherwise:* the gate runs locally
and its result is attested to the pull request as a status, when it cannot
run on the available runners; the status is then the required check.

**DT7.2 One definition of the gate.** One command runs the whole gate, and
CI calls that same command. A developer can reproduce a CI failure locally
with it. *Otherwise:* none. [19]

**DT7.3 Pipeline hygiene.** Every job has a timeout; runs for a superseded
commit on a pull request are cancelled; dependencies are cached; deploy jobs
never run concurrently for one environment. *Otherwise:* none.

**DT7.4 Runners.** Hosted runners. *Otherwise:* self-hosted, when hardware,
network reach or cost requires it; they are then ephemeral and never run
code from forks.

## 8. CI live state

**DT8.1 Speed.** The pull-request gate finishes in ten minutes at the
median and fifteen at the 90th percentile. *Otherwise:* a target the
engineer names, when the suite cannot reach that without dropping tiers; it
is still written down.

**DT8.2 Reliability.** On the default branch at least 95% of runs pass, and
no more than 2% of runs need a re-run. A flaky test is fixed or quarantined
with a ticket within a week. *Otherwise:* none.

**DT8.3 A red default branch.** It is fixed or reverted within an hour, and
nothing else merges until it is green. *Otherwise:* within a working day,
when solo.

## 9. Quality gates

**DT9.1 What blocks a merge.** Build, lint, type check, unit and
integration tests, and a secret scan. All are required checks.
*Otherwise:* end-to-end tests are also required, when they finish inside
the DT8.1 budget.

**DT9.2 No advisory checks.** A check is either required or removed. A step
allowed to fail (`continue-on-error`, `|| true`) carries a ticket and an end
date. *Otherwise:* none.

**DT9.3 Coverage.** A ratchet: coverage may not fall below the recorded
baseline, per package. No fixed percentage. *Otherwise:* a fixed threshold,
when a regime names one; no coverage gate, when there are no tests yet
(then the gap is the tests, not the gate).

**DT9.4 What blocks a production deploy.** The commit passed the gate, the
same artefact ran in staging and passed a smoke test there, and no open
dependency or image vulnerability is rated high or critical.
*Otherwise:* none. [10, 14]

## 10. Deploy mechanics and branch-to-environment mapping

**DT10.1 The mapping.** A merge to the default branch deploys to staging
automatically. Production is a promotion of that same artefact, started by
one action after staging is green. *Otherwise:* continuous deployment to
production with no manual step, when DT8 and DT9 targets are met and
rollback (DT10.5) is rehearsed; a merge to `production`, when DT4.1 kept
that branch.

**DT10.2 Who deploys.** Only the pipeline deploys. Anyone who may merge may
start a production promotion (subject to DT2.4). Nobody deploys from their
own machine. *Otherwise:* none.

**DT10.3 Strategy.** Rolling or blue-green, with the new version taking
traffic only after its health check passes; no downtime. *Otherwise:* in
place with a short outage, before there are users; canary, at a scale where
a percentage of traffic is a meaningful sample.

**DT10.4 Database migrations.** Run by the pipeline as its own step before
the new version starts. Each is backward compatible with the version still
running (expand, then contract in a later release). Never run by hand and
never at application start when more than one instance runs.
*Otherwise:* none. [15]

**DT10.5 Verification and rollback.** After each deploy an automated check
exercises the service; failure rolls back automatically. A rollback is one
pipeline action that redeploys the previous artefact, takes under ten
minutes and has been tried in the last quarter. *Otherwise:* none.

## 11. Release flow

**DT11.1 The path.** One path for every change: working branch → pull
request → default branch → staging → production, and from there to the
stores if there is an app. Write the path with this repository's names.
*Otherwise:* the path through `production`, when DT4.1 kept that branch.

**DT11.2 Versions.** A hosted service is versioned by the pipeline (commit
SHA plus a date or build number); nobody edits a version by hand. Semantic
versions are for things users install: libraries, CLIs, mobile and desktop
apps. *Otherwise:* none.

**DT11.3 Record of a release.** Every production deploy creates a tag and a
release with notes generated from the merged pull-request titles.
*Otherwise:* none.

**DT11.4 Hotfixes.** The same path as any change, taken faster. No hotfix
branch. If the default branch holds work that must not ship, that work is
behind a flag. *Otherwise:* a branch cut from the release tag, when several
released versions are supported at once.

**DT11.5 Cadence.** Release on demand, on any working day, in small
batches. No scheduled release trains and no freezes. *Otherwise:* a train
on a fixed day, for store releases (DT12) or when customers need notice.

## 12. Mobile and store distribution

Record every decision `n/a` when the scan's item 12 is `n/a`.

**DT12.1 Test and production are separate apps.** Each environment has its
own application identifier (for example `com.example.app` and
`com.example.app.staging`), its own store listing (the staging one
internal-only), and a visibly different name and icon, so that both install
side by side and nobody mistakes one for the other. *Otherwise:* one app
with store tracks only, when there is no staging backend for the app to
point at.

**DT12.2 A build talks to one backend.** The environment is fixed at build
time per variant. A production build has no way to switch environment at
run time. *Otherwise:* none.

**DT12.3 Building and signing.** In CI or a build service, never on a
laptop. Signing keys and store credentials live in that service's secret
store and at least two people can reach them. *Otherwise:* none.

**DT12.4 What triggers a store build.** A merge to the default branch
builds the staging app and sends it to internal testers. A production build
is made from a release tag on the default branch. There are no per-platform
production branches (`prod-ios`, `prod-android`). *Otherwise:* a
short-lived `release/<version>` branch cut from the default branch, when
store review takes long enough that fixes must land on the candidate while
the default branch moves on.

**DT12.5 Testing channels.** Staging app: TestFlight internal and Play
internal testing. Production candidate: TestFlight external or Play closed
testing before release. *Otherwise:* none.

**DT12.6 Version and build numbers.** The marketing version is a semantic
version kept in the repository; the build number is set by CI and only
increases. *Otherwise:* none.

**DT12.7 Over-the-air updates.** One channel per variant. An update goes
out only to binaries of a compatible runtime version, only for changes that
need no new native code, staging first. *Otherwise:* no over-the-air
updates, when the app has no such mechanism.

**DT12.8 Rollout.** Production releases are phased (iOS phased release;
Play staged rollout from 10%) and halted when the crash rate rises. The
pipeline submits, using a role account. *Otherwise:* none.

## 13. Configuration and secrets delivery

**DT13.1 Where secrets live.** In the platform's secret store, one set per
environment. CI holds only what it needs to deploy. Nothing secret is in
the repository, and `.env.example` names every variable. *Otherwise:* a
dedicated vault, when several platforms share secrets.

**DT13.2 CI to cloud.** Short-lived credentials through OIDC federation. No
long-lived cloud keys stored as CI secrets. *Otherwise:* a scoped,
rotated deploy token, when the provider offers no federation.

**DT13.3 Scope.** Production secrets are readable only by jobs running in
the protected production environment, never by pull-request runs.
*Otherwise:* none.

**DT13.4 Rotation.** Every secret has an owner and is rotated at least
yearly, whenever someone with access leaves, and at once after exposure. A
secret found in git history is rotated, not only removed. *Otherwise:* none.

**DT13.5 Production flags.** Changing a feature flag in production is
limited to named roles and leaves an audit record. *Otherwise:* `n/a`, when
there is no flag service.

## 14. Infrastructure and pipeline security

**DT14.1 Workflow permissions.** The default token is read-only, and each
job that needs more declares it in a `permissions:` block. *Otherwise:* none.

**DT14.2 Third-party actions.** Pinned to a full commit SHA and updated by
the upgrade bot. *Otherwise:* none.

**DT14.3 Untrusted code.** Code from forks never runs with secrets or a
write token. `pull_request_target` is not used with a checkout of the pull
request's code. *Otherwise:* none.

**DT14.4 Scanning.** Secret scanning with push protection, dependency
alerts, and image scanning are on. High and critical findings are triaged
within seven days. *Otherwise:* none.

**DT14.5 Network exposure.** Only the edge is public. Data stores and
admin interfaces are reachable only from the application's network or
through authenticated access. *Otherwise:* none.

**DT14.6 People's access.** Two-factor authentication is enforced for the
organisation and every provider; no shared accounts; each person has the
least role that lets them work. *Otherwise:* none. [22]

**DT14.7 Encryption.** In transit everywhere, and at rest for stores and
backups. *Otherwise:* none.

**DT14.8 Provenance.** No SBOM or signed provenance. *Otherwise:* both,
when software is distributed to customers or a regime asks for them.

## 15. Data operations

**DT15.1 Managed stores.** Databases and queues are managed services.
*Otherwise:* self-run, under the same conditions as DT1.1.

**DT15.2 Backups.** Automated, at least daily, with point-in-time recovery
on the primary store, kept 30 days, in a different account or region from
the data. *Otherwise:* seven days' retention, before there are users.

**DT15.3 Recovery.** A restore is tested at least every quarter and
recorded. Recovery point and recovery time objectives are written down
(default: one hour of data, four hours to restore). *Otherwise:* objectives
the engineer names.

**DT15.4 Access to production data.** No standing access. Access is
granted for a stated reason, time-limited and logged. *Otherwise:* standing
read access for the solo engineer, logged.

**DT15.5 Migration identity.** Migrations run as a dedicated role. The
application's own role cannot change the schema. *Otherwise:* none.

## 16. Scaling and capacity

**DT16.1 Redundancy.** At least two instances of each production service,
in different zones of one region. *Otherwise:* one instance, before there
are paying users; multi-region, only against a stated availability target
that one region cannot meet.

**DT16.2 Limits.** Autoscaling has an explicit minimum and maximum, and
every workload has resource limits. *Otherwise:* fixed size, when load is
flat and known.

**DT16.3 Protection at the edge.** Rate limits are applied at the edge.
*Otherwise:* none.

**DT16.4 Known ceiling.** The capacity ceiling of the current setup is
measured once and written down, and measured again before a launch or a
tenfold growth. No routine load tests. *Otherwise:* routine load tests in
the pipeline, when performance is a selling point.

## 17. Observability

**DT17.1 Signals.** Structured logs in one place kept 30 days, metrics, and
error tracking, each tagged with the release. Tracing once there is more
than one service. *Otherwise:* none.

**DT17.2 Alerts.** Alerts fire on what users feel (errors, latency,
availability) and on what is about to break (saturation, queue age,
certificate expiry). Each reaches a person and links to a runbook. An alert
nobody acts on is deleted. *Otherwise:* none.

**DT17.3 Outside-in checks.** A synthetic check from outside the platform
on every public endpoint and on the main user journey. *Otherwise:* none.

**DT17.4 Objectives.** One to three service-level objectives on the main
journeys, measured. *Otherwise:* none yet, before launch.

## 18. Incidents and operations practice

**DT18.1 On call.** Once there are paying users someone is always the
named responder. A rota with three or more engineers. *Otherwise:* alerts
to the solo engineer, with the hours covered stated to users.

**DT18.2 Runbooks.** For deploy, rollback, restore, secret rotation, and
each alert. Each has been followed by someone other than its author.
*Otherwise:* none.

**DT18.3 Incidents.** A light process: declare it, one channel, one lead.
A blameless written review follows every user-facing incident, and its
actions are tracked to done. *Otherwise:* none.

**DT18.4 Manual operations.** Anything done by hand more often than
monthly is automated or scheduled. *Otherwise:* none.

## 19. Developer environment

**DT19.1 Setup.** From clone to a running system in at most three
documented commands and fifteen minutes, with tool versions pinned by a
version file. *Otherwise:* none.

**DT19.2 Local services.** Provided by a compose file or dev container.
Nobody develops against a shared remote database. *Otherwise:* none.

**DT19.3 Local checks.** The commands CI runs (DT7.2). Pre-commit hooks do
only fast work (format, lint) and can be skipped. *Otherwise:* none.

## 20. Dependency and platform upgrades

**DT20.1 Automation.** An upgrade bot runs weekly and groups minor and
patch updates. Major versions are separate pull requests handled by a
person. Security updates come at once, ungrouped. *Otherwise:* none. [6]

**DT20.2 Age.** No upgrade pull request stays open longer than 30 days: it
is merged, or closed with a reason. *Otherwise:* none.

**DT20.3 Supported versions.** Every runtime, base image and platform
version is in support, and is upgraded at least three months before its
end-of-support date. Images are rebuilt at least monthly. *Otherwise:* none.

## 21. Cost

**DT21.1 Budgets.** A budget with alerts at 50%, 80% and 100% for each
provider. *Otherwise:* none.

**DT21.2 Review.** One named role looks at the bill each month, and
resources are tagged by environment and service so it can be read.
*Otherwise:* none.

**DT21.3 Non-production cost.** Previews and staging stop or scale to zero
when idle. *Otherwise:* always on, when staging must match production's
warm behaviour.

## 22. Access and knowledge concentration

**DT22.1 Two people for everything critical.** At least two people can do
each of: deploy, roll back, restore, rotate secrets, submit to the stores,
change DNS, pay the bill. *Otherwise:* when solo, a documented break-glass
route held by a trusted second person.

**DT22.2 Administrators.** Two or three administrators of the repository
and of each provider. Everyone else has the least role that works.
*Otherwise:* none.

**DT22.3 Break-glass.** One documented emergency route, with credentials
stored apart, its use logged, and tried once a year. *Otherwise:* none.

**DT22.4 Leaving.** A checklist removes a leaver's access everywhere and
rotates what they could read (DT13.4). *Otherwise:* none.

## 23. Documentation versus reality

**DT23.1 One description of how to ship.** One document (`CONTRIBUTING.md`
or `docs/shipping.md`) states the branch model, the merge rules and the
release flow, and agrees with the scan. Other documents link to it rather
than repeat it. *Otherwise:* none.

**DT23.2 Guidance for agents.** `AGENTS.md` or `CLAUDE.md` says how an
agent ships a change here: which branch to cut from, which command is the
gate, what it must never do. *Otherwise:* none.

**DT23.3 Keeping it true.** A change to how the repository ships updates
that document in the same pull request, and `devops-scan` is rerun at least
quarterly. *Otherwise:* none.
