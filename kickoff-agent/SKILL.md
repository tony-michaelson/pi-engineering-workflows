---
name: kickoff-agent
description: Kick off a Pi agent on a GitHub issue in its own herdr workspace — clone a fresh folder <issue>-<slug> beside the developer's checkout, branch off the freshly fetched base, run the project's setup, open an unfocused herdr workspace and start pi with a filled brief that either ships the issue end to end (build, self-review, validate, PR, optional merge) or only prepares a plan. Load when asked to "kick off" or "start an agent" on an issue number, or to dispatch several issues to parallel agents.
---

# Kick off an issue agent

One issue, one fresh clone, one herdr workspace, one pi session. The project
folder holds clones only: the developer's own checkout (the *reference*) plus
one `<issue>-<short-kebab-title>/` per dispatched issue (e.g.
`201-live-sash-drag`). Folders are never reused; the developer deletes them.

Resolve bundled paths relative to this skill's directory, not the repository.
Every git and herdr step goes through [`scripts/dispatch.sh`](scripts/dispatch.sh);
run it rather than retyping its steps.

## Project setup (once per project)

The dispatcher finds the project folder from `$KICKOFF_ROOT`, else the nearest
ancestor of the current directory holding `kickoff.conf`. If there is none, ask
the developer for the values below and write it with them. It is `KEY=value`
lines, read literally (never sourced); `~/` expands in paths.

```
REPO=owner/name                 # required
BASE=staging                    # branch to cut from and PR into (default main)
REFERENCE=staging               # the developer's checkout in this folder: objects and COPY files come from it
SESSION=my-project              # herdr session for agent workspaces (default: the current one)
INSTALL=CI=1 pnpm install --frozen-lockfile   # run in each new clone (optional)
COPY=apps/desktop/resources/bin # gitignored files to copy from REFERENCE (repeatable, optional)
MODEL=provider/model            # pi model (default: pi's own)
SKILL=~/path/to/a/skill         # extra skills for the agent (repeatable)
SYSTEM_PROMPT=~/path/rules.md   # appended to the agent's system prompt (repeatable)
VALIDATE=npm run validate       # the full check the agent runs once after review
LOCK=/tmp/my-project-validate.lock   # flock file serialising heavy runs across agents
TICKET=SHFT-{ISSUE}             # PR title prefix; {ISSUE} is the issue number (default #{ISSUE})
MERGE=squash                    # none (default: stop at a green PR) | merge | squash | rebase
RULES=~/path/project-rules.md   # project-specific hard rules appended to the brief
```

Agents need the package's skills (`self-review-auto`, `test-writing`,
`commit-workflow`, `pr-workflow`). Install the package with `pi install`, or
name this package's skill directories with `SKILL=`.

## Steps

1. **Read the issue header:** `gh issue view <N> --repo <REPO> --json number,title,state`.
   It must be open. Don't read the body here; the agent does.
2. **Name it:** folder `<N>-<slug>` (2–4 words from the title, lowercase
   kebab, at most ~45 characters), branch `issue-<N>-<slug>` unless the
   repository has its own branch convention, workspace label `#<N> <slug>`.
3. **Check for conflicts** with the agents already running: open workspaces
   labelled `#<N> …` and open PRs. If the new issue touches the same files or
   area, or the same paragraph of a shared doc (agent instructions, a
   changelog), tell the developer which issues collide and wait for a yes. Say
   which issues can run in parallel.
4. **Clone:** `dispatch.sh check <name>`, then `dispatch.sh new <name> <branch>`.
   It refuses a used folder or label, clones (borrowing objects from the
   reference), fetches and branches off `origin/<BASE>`, verifies HEAD, copies
   `COPY` paths and runs `INSTALL`. Setup can take minutes: run it in the
   background when the session allows.
5. **Brief:** `dispatch.sh brief <name> <N> ship|prepare <file> [<ticket-id>]`, with the
   file in a scratch directory outside every clone (no quotes or `$` in the
   path). `ship` builds, self-reviews, validates, opens the PR and merges per
   `MERGE`; `prepare` reports a plan and changes nothing. PR titles are
   `<ticket-id>: <description>` (e.g. `SHFT-493: Reset leaderboard month at
   portal-local midnight`); pass `<ticket-id>` when the ticket lives in another
   tracker and its number differs from the issue's. Read the filled brief
   before launching.
6. **Launch:** `dispatch.sh launch <name> "#<N> <slug>" <file>`. It re-checks
   the label, opens the workspace without focus, starts
   `pi --approve` (trusts the clone's project files) with the brief, and waits
   up to 20 s for herdr to report pi.
7. **Report:** folder, branch, workspace label and pane, mode, and what the
   agent will do (PR, merge or not, close the issue). Don't watch the pane
   unless asked.

Several issues: run steps 1–4 for each (clones can run in parallel); launch
each once its clone is ready.

## Closing out

When the developer says an agent is done: read its final report
(`herdr --session <SESSION> pane read <pane>`), confirm it is idle, pull the
merged base into the reference checkout (fast-forward only, clean tree), and
close its workspace (`herdr --session <SESSION> workspace close <id>`, the id
from `workspace list`). Leave the clone folder unless asked to delete it.

## Gotchas

- A failed clone removes its folder; a failed `INSTALL` leaves the clone and
  its log (`.kickoff-install.log`) for inspection, and the name stays taken.
- Closing keywords (`Fixes #N`) fire only on merges into the default branch;
  with a different `BASE` the ship brief closes the issue by hand.
- Agents sharing one host compete for CPU: without `LOCK`, parallel full
  validations produce timeouts and false failures.
- The launch command is typed into the pane's shell, quoted for bash or zsh.
- Never close, rename or reuse a workspace or folder to make room for a new
  one.
