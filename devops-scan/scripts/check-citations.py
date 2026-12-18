#!/usr/bin/env python3
"""Check a devops-scan output file.

usage: check-citations.py <devops.md> [--repo DIR]

Checks, against the commit named in the file's `Commit:` header:
  - all 23 item sections are present, in order, each with a valid Status
    (and a Coverage line when examined or sampled);
  - every claim line is `- D<item>.<n> [tag] text`, in its own item's
    section, with a known tag and an ID used once (retired IDs included);
  - every `observed` claim carries a citation, a `queried:` note (a
    provider read) or a `searched:` note (an absence);
  - every `path:line` citation names a file that exists at that commit and
    has that many lines.

Exits 0 when clean, 1 with one problem per line otherwise. Reads git objects
only; runs nothing from the repository.
"""

import argparse
import re
import subprocess
import sys
from pathlib import Path

ITEMS = 23
STATUSES = {"examined", "sampled", "not examined", "n/a"}
TAGS = {"observed", "inferred", "stated", "unknown"}

HEADING = re.compile(r"^## (\d+)\. \S")
OTHER_HEADING = re.compile(r"^## ")
CLAIM = re.compile(r"^\s*- D(\d+)\.(\d+)\b\s*(?:\[([^\]]*)\])?")
RETIRED = re.compile(r"^\s*- D(\d+)\.(\d+) retired\b")
COMMIT = re.compile(r"^Commit:\s*`?([0-9a-f]{40})`?\s*$", re.M)
CITATION = re.compile(r"(?<![\w/.@:+-])([\w@+.-]+(?:/[\w@+.-]+)*):(\d+)(?:-(\d+))?(?![\w:])")
FENCE = re.compile(r"^\s*(```|~~~)")


def git(repo, *args):
    return subprocess.run(
        ["git", "-C", str(repo), *args], capture_output=True, check=False
    )


class Tree:
    """Line counts of files at one commit, read lazily."""

    def __init__(self, repo, sha):
        self.repo, self.sha, self.cache = repo, sha, {}
        listed = git(repo, "ls-tree", "-r", "--name-only", "-z", sha)
        self.paths = set(listed.stdout.decode("utf-8", "replace").split("\0"))

    def lines(self, path):
        if path not in self.paths:
            return None
        if path not in self.cache:
            blob = git(self.repo, "show", f"{self.sha}:{path}").stdout
            self.cache[path] = blob.count(b"\n") + (
                1 if blob and not blob.endswith(b"\n") else 0
            )
        return self.cache[path]


def looks_like_path(path, tree):
    return path in tree.paths or "/" in path or re.search(r"\.[A-Za-z]\w*$", path)


def check(text, tree):
    problems = []
    statuses, tags, seen = {}, {}, {}
    item, order, in_fence = None, [], False
    has_status, has_coverage = {}, {}

    for number, line in enumerate(text.splitlines(), 1):
        if FENCE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue

        heading = HEADING.match(line)
        if heading:
            item = int(heading.group(1))
            order.append(item)
            continue
        if OTHER_HEADING.match(line):
            item = None

        if item is not None and line.startswith("Status:"):
            value = line[len("Status:"):].strip()
            has_status[item] = value
            if value not in STATUSES:
                problems.append(f"line {number}: item {item} has status '{value}'; use one of {sorted(STATUSES)}")
            else:
                statuses[value] = statuses.get(value, 0) + 1
        if item is not None and line.startswith("Coverage:") and line[len("Coverage:"):].strip():
            has_coverage[item] = True

        retired = RETIRED.match(line)
        claim = None if retired else CLAIM.match(line)
        if retired or claim:
            match = retired or claim
            claim_id = f"D{match.group(1)}.{match.group(2)}"
            if claim_id in seen:
                problems.append(f"line {number}: {claim_id} is already used on line {seen[claim_id]}")
            seen[claim_id] = number
        if claim:
            tag = claim.group(3)
            if tag not in TAGS:
                problems.append(f"line {number}: {claim_id} needs one tag of {sorted(TAGS)}, found '{tag}'")
            else:
                tags[tag] = tags.get(tag, 0) + 1
            if item is None:
                problems.append(f"line {number}: {claim_id} is outside any item section")
            elif int(claim.group(1)) != item:
                problems.append(f"line {number}: {claim_id} is in the section of item {item}")

        cited = False
        for found in CITATION.finditer(line):
            path, first, last = found.group(1), int(found.group(2)), found.group(3)
            if line[max(0, found.start() - 3):found.start()].endswith("://"):
                continue
            if not looks_like_path(path, tree):
                continue
            count = tree.lines(path)
            if count is None:
                problems.append(f"line {number}: {path} does not exist at {tree.sha[:7]}")
                continue
            cited = True
            end = int(last) if last else first
            if first < 1 or end < first or end > count:
                problems.append(f"line {number}: {found.group(0)} is outside the file ({count} lines at {tree.sha[:7]})")
        noted = "searched:" in line or "queried:" in line
        if claim and claim.group(3) == "observed" and not cited and not noted:
            problems.append(f"line {number}: {claim_id} is observed but has no valid citation and no 'queried:' or 'searched:' note")

    expected = list(range(1, ITEMS + 1))
    if order != expected:
        missing = [n for n in expected if n not in order]
        if missing:
            problems.append(f"missing item sections: {missing}")
        else:
            problems.append(f"item sections are out of order or repeated: {order}")
    for n in order:
        if n not in has_status:
            problems.append(f"item {n} has no 'Status:' line")
        elif has_status[n] in ("examined", "sampled") and n not in has_coverage:
            problems.append(f"item {n} is {has_status[n]} but has no 'Coverage:' line")

    return problems, statuses, tags


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("file", type=Path)
    parser.add_argument("--repo", type=Path, default=None, help="repository root (default: the file's directory)")
    options = parser.parse_args()

    text = options.file.read_text(encoding="utf-8")
    repo = options.repo or options.file.resolve().parent
    commit = COMMIT.search(text)
    if not commit:
        print("no 'Commit: <40-character SHA>' header line", file=sys.stderr)
        return 1
    sha = commit.group(1)
    if git(repo, "cat-file", "-e", f"{sha}^{{commit}}").returncode != 0:
        print(f"commit {sha} is not in the repository at {repo}", file=sys.stderr)
        return 1

    problems, statuses, tags = check(text, Tree(repo, sha))
    for problem in problems:
        print(problem)
    summary = ", ".join(f"{count} {name}" for name, count in sorted(statuses.items()))
    claims = ", ".join(f"{count} {name}" for name, count in sorted(tags.items()))
    print(f"items: {summary or 'none'}; claims: {claims or 'none'}; problems: {len(problems)}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
