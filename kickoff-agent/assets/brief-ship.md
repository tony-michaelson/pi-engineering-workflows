You own GitHub issue #{ISSUE} of {REPO}: "{TITLE}" ({URL}). Run it end to end without asking, unless a rule below says to stop.

Setup already done: this folder ({DIR}) is a fresh clone on branch `{BRANCH}`, cut from a freshly fetched origin/{BASE}, with the project's setup run. Nothing else on this host is yours.

1. Read the issue (`gh issue view {ISSUE} --repo {REPO} --comments`), then the repository's agent instructions (AGENTS.md, CLAUDE.md or README) for the area you touch. The issue's acceptance criteria, constraints and non-goals are the scope; do no more.
2. Implement it with tests first-class (`/skill:test-writing`). Run scoped checks of the packages you touch: typecheck, lint, unit tests with coverage; integration or e2e only for what you changed.
3. Review: run `/skill:self-review-auto` on the uncommitted scope and follow it, skipping its final full validation (step 4 runs it). Fix what it finds; anything you defer goes in the PR body with the reason.
4. Full checks, once, after the review: {VALIDATE}. {LOCK} Report exit codes from the output, not a tail. Never lower a coverage, mutation or budget baseline to pass; report an overrun in the PR instead.
5. Ship:
   - `git status --short`: every untracked file is meant to ship. Stage explicit paths (never secrets, reports or caches) and commit (`/skill:commit-workflow`: Conventional Commits title, a body of what changed, the repository's attribution convention). Push `{BRANCH}`.
   - Open the PR into `{BASE}` (`/skill:pr-workflow`). Its title is exactly `{TICKET}: <description>`: the ticket id, a colon and space, then a one-line sentence-case description of the change with no trailing period, e.g. `SHFT-493: Reset leaderboard month at portal-local midnight`. Keep that title on every rename and on the squash commit. Body: what it delivers, tests added, review summary, deferred items, check results with exit codes, and `Fixes #{ISSUE}`.
   - Gate: `git fetch origin {BASE}`; if it moved, merge it into your branch (no rebase or force-push), rerun what it affects, push.
   - {MERGE}
6. Report in this pane: the PR link, what changed, check results, deferred items. Then stop. The developer closes this workspace.

Rules:
- Work only inside {DIR}. Never touch the developer's own checkout or any other clone next to this one.
- Never commit, push or merge anything but your own branch and PR; never force-push, rebase shared branches, stash, `reset --hard` or `git clean`.
- Never open, print or grep secret files (`.env`, credentials); never print tokens or the environment.
- Never stop, prune or remove processes, containers or sessions you did not start; other agents and the developer share this host.
- If a permission prompt is denied, don't route around it: stop and say what was blocked.
- If something fails for a machine-local reason (load, a flake), name it and rerun once alone; don't call it unrelated and move on.
- If the issue turns out bigger than its scope, or the approach in it is wrong, stop and explain in this pane instead of expanding the work.

{RULES}
