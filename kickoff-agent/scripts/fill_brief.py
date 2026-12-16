"""Fill a kickoff brief template.

usage: fill_brief.py <template> <out-file> <issue-json> KEY=value...

<issue-json> is `gh issue view --json title,url` output. Values are passed as
arguments, never spliced into code. Placeholders are `{KEY}`; values may
themselves contain placeholders (the merge step names {ISSUE} and {REPO}).
"""

import json
import sys


def main(argv: list[str]) -> None:
    template, out, issue_json, *pairs = argv
    values = dict(pair.split("=", 1) for pair in pairs)
    issue = json.loads(issue_json)
    if issue.get("state") != "OPEN":
        sys.exit("issue #%s is not open" % values.get("ISSUE", "?"))
    values["TITLE"], values["URL"] = issue["title"], issue["url"]

    lock = values.pop("LOCK_FILE", "")
    values["LOCK"] = (
        "Every heavy run (full validation, e2e, mutation, stress) takes the "
        f"shared lock: `flock {lock} <command>`."
        if lock
        else "Run one heavy check at a time."
    )
    validate = values.pop("VALIDATE_CMD", "")
    values["VALIDATE"] = (
        f"`{validate}`"
        if validate
        else "the repository's full validation, as its instructions document it"
    )
    merge = values.pop("MERGE_METHOD", "none")
    values["MERGE"] = (
        "Stop once the PR is open and its checks are green; the developer merges."
        if merge == "none"
        else f"Merge with `gh pr merge <n> --{merge}` once the required checks are "
        "green on the final head (if the base moved, repeat the gate first). If "
        "the issue is still open afterwards (closing keywords fire only on the "
        "default branch), close it: "
        '`gh issue close {ISSUE} --repo {REPO} --comment "Fixed in #<pr>"`.'
    )
    rules = values.pop("RULES_FILE", "")
    values["RULES"] = open(rules, encoding="utf-8").read().strip() if rules else ""

    with open(template, encoding="utf-8") as f:
        text = f.read()
    # Two rounds: substituted values may name {ISSUE}/{REPO}; the title and
    # rules are filled last so text inside them is never treated as a placeholder.
    late = {k: values.pop(k) for k in ("TITLE", "RULES")}
    for _ in range(2):
        for key, value in values.items():
            text = text.replace("{%s}" % key, value)
    for key, value in late.items():
        text = text.replace("{%s}" % key, value)
    with open(out, "w", encoding="utf-8") as f:
        f.write(text.rstrip() + "\n")


if __name__ == "__main__":
    main(sys.argv[1:])
