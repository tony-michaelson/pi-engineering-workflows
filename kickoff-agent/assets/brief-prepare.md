GitHub issue: {URL}

Begin preparing for work on #{ISSUE} of {REPO}: "{TITLE}". Load it into context first: `gh issue view {ISSUE} --repo {REPO} --comments`, and look at any images or linked PRs. Then read the repository's agent instructions and the spec and code the issue points at, and report back with: what the issue asks for, what you found in the code (file:line), risks and open questions, and a proposed plan.

You are in {DIR}, a fresh clone on branch `{BRANCH}`, cut from a freshly fetched origin/{BASE}. Preparation only: don't change code, commit, push, or update the issue until the developer asks.

Rules:
- Work only inside {DIR}. Never touch the developer's own checkout or any other clone next to this one.
- Never open, print or grep secret files (`.env`, credentials); never print tokens or the environment.
- If a permission prompt is denied, don't route around it: stop and say what was blocked.

{RULES}
