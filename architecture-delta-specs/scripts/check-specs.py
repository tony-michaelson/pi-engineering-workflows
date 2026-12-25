#!/usr/bin/env python3
"""Check a architecture-delta-specs initiative file and its briefs against the delta.

usage: check-specs.py <architecture-delta.initiative.md> --delta <architecture-delta.md>

Checks:
  - the initiative's `Scan commit:` equals the delta's;
  - "Coverage" lists every decision whose verdict is `gap` in the delta
    exactly once, and no decision that is not a gap there;
  - each covered decision names a brief that exists beside the initiative,
    or is `parked` with a note;
  - each brief names its initiative, mentions every decision the coverage
    table assigns to it, and mentions no decision the delta does not hold;
  - a brief that is still a stub (`kind: request-for-spec`) has the required
    sections, an `Acceptance criteria` section with numbered items, and no
    `owner:`;
  - every brief in "Packages, in order" has at least one decision in
    "Coverage", unless its state is done.

Exits 0 when clean, 1 with one problem per line otherwise. Reads files only.
"""

import argparse
import re
import sys
from pathlib import Path

DECISION_PREFIX = "AT"

DECISION_LINE = re.compile(rf"^- ({DECISION_PREFIX}\d+\.\d+)\b")
DECISION_REF = re.compile(rf"\b{DECISION_PREFIX}\d+\.\d+\b")
VERDICT = re.compile(r"^\s+Verdict:\s*(.*)$")
HEADING = re.compile(r"^## (.*)$")
STEM = re.compile(r"`([a-z0-9][a-z0-9-]*)`")
SHA = re.compile(r"^Scan commit:\s*`?([0-9a-f]{40})`?\s*$", re.M)
NUMBERED = re.compile(r"^\d+\. \S", re.M)
SECTIONS = ["Problem", "Target", "Scope", "Approach", "Transition and rollback", "Acceptance criteria", "Open questions"]


def delta_decisions(text):
    """Return (all decision IDs, the IDs whose verdict is gap)."""
    known, gaps, current = set(), set(), None
    for line in text.splitlines():
        found = DECISION_LINE.match(line)
        if found:
            current = found.group(1)
            known.add(current)
            continue
        verdict = VERDICT.match(line)
        if verdict and current and verdict.group(1).strip().startswith("gap"):
            gaps.add(current)
        elif line.strip() and not line.startswith(" "):
            current = None
    return known, gaps


def table_rows(text, heading):
    rows, inside = [], False
    for number, line in enumerate(text.splitlines(), 1):
        found = HEADING.match(line)
        if found:
            inside = found.group(1).strip().lower().startswith(heading)
            continue
        if inside and line.lstrip().startswith("|"):
            cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
            if cells and not set(cells[0]) <= set("-: ") and cells[0].lower() not in ("decision", "#"):
                rows.append((number, cells))
    return rows


def frontmatter(text):
    if not text.startswith("---\n"):
        return {}
    end = text.find("\n---", 4)
    block = text[4:end] if end != -1 else ""
    fields = {}
    for line in block.splitlines():
        if ":" in line and not line.lstrip().startswith("#"):
            key, value = line.split(":", 1)
            fields[key.strip()] = value.split("#")[0].strip()
    return fields


def check(initiative_path, initiative, delta):
    problems = []
    known, gaps = delta_decisions(delta)
    name = initiative_path.name.split(".")[0]

    theirs, ours = SHA.search(delta), SHA.search(initiative)
    if not theirs:
        problems.append("the delta has no 'Scan commit: <40-character SHA>' header: it is not a delta output")
    if not ours:
        problems.append("the initiative has no 'Scan commit: <40-character SHA>' line")
    elif theirs and ours.group(1) != theirs.group(1):
        problems.append(f"the initiative is planned against scan {ours.group(1)[:7]} but the delta is at {theirs.group(1)[:7]}: update the plan")

    assigned, seen = {}, {}
    for number, cells in table_rows(initiative, "coverage"):
        found = DECISION_REF.fullmatch(cells[0])
        if not found:
            problems.append(f"line {number}: '{cells[0]}' is not a decision ID")
            continue
        ident = cells[0]
        if ident in seen:
            problems.append(f"line {number}: {ident} is already covered on line {seen[ident]}")
            continue
        seen[ident] = number
        if ident not in gaps:
            reason = "is not a gap in the delta" if ident in known else "is not a decision in the delta"
            problems.append(f"line {number}: {ident} {reason}")
        target = cells[1] if len(cells) > 1 else ""
        stem = STEM.fullmatch(target)
        if stem:
            assigned.setdefault(stem.group(1), []).append(ident)
        elif target.lower() == "parked":
            if len(cells) < 3 or not cells[2]:
                problems.append(f"line {number}: {ident} is parked without a reason in the Note column")
        else:
            problems.append(f"line {number}: {ident} needs a brief stem in backticks or 'parked', found '{target}'")
    for ident in sorted(gaps - set(seen)):
        problems.append(f"{ident} is a gap in the delta but is not in 'Coverage'")

    for number, cells in table_rows(initiative, "packages"):
        stem = STEM.fullmatch(cells[1]) if len(cells) > 1 else None
        if not stem:
            problems.append(f"line {number}: the Brief column needs a stem in backticks")
            continue
        state = cells[-1].lower()
        if state not in ("open", "claimed", "done"):
            problems.append(f"line {number}: state '{cells[-1]}' is not open, claimed or done")
        if stem.group(1) not in assigned and state != "done":
            problems.append(f"line {number}: `{stem.group(1)}` closes no decision in 'Coverage'")
            assigned.setdefault(stem.group(1), [])

    for stem, decisions in sorted(assigned.items()):
        path = initiative_path.parent / f"{stem}.md"
        if not path.is_file():
            problems.append(f"{path.name} does not exist beside the initiative")
            continue
        text = path.read_text(encoding="utf-8")
        fields = frontmatter(text)
        if fields.get("initiative") != name:
            problems.append(f"{path.name}: frontmatter needs 'initiative: {name}'")
        for ident in decisions:
            if not re.search(rf"\b{re.escape(ident)}\b", text):
                problems.append(f"{path.name}: does not mention {ident}, which 'Coverage' assigns to it")
        for ident in sorted(set(DECISION_REF.findall(text)) - known):
            problems.append(f"{path.name}: {ident} is not a decision in the delta")
        if fields.get("kind") != "request-for-spec":
            continue
        if fields.get("owner"):
            problems.append(f"{path.name}: has an owner but is still 'kind: request-for-spec'; a claimed brief drops the kind")
        if not fields.get("requester"):
            problems.append(f"{path.name}: frontmatter needs 'requester:'")
        headings = {found.group(1).strip() for found in map(HEADING.match, text.splitlines()) if found}
        for section in SECTIONS:
            if section not in headings:
                problems.append(f"{path.name}: has no '## {section}' section")
        if "Acceptance criteria" in headings:
            body = text.split("## Acceptance criteria", 1)[1].split("\n## ", 1)[0]
            if not NUMBERED.search(body):
                problems.append(f"{path.name}: 'Acceptance criteria' has no numbered item")

    return problems, len(gaps), len(seen), len(assigned)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("initiative", type=Path)
    parser.add_argument("--delta", type=Path, required=True, help="the delta file the plan rests on")
    options = parser.parse_args()

    problems, gaps, covered, briefs = check(
        options.initiative,
        options.initiative.read_text(encoding="utf-8"),
        options.delta.read_text(encoding="utf-8"),
    )
    for problem in problems:
        print(problem)
    print(f"gaps in the delta: {gaps}; covered: {covered}; briefs: {briefs}; problems: {len(problems)}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
