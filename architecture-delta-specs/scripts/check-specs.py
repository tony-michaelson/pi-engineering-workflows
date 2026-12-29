#!/usr/bin/env python3
"""Check an architecture-delta-specs initiative file and its specs against the delta.

usage: check-specs.py <architecture-delta.initiative.md> --delta <architecture-delta.md>

Checks:
  - the initiative's `Scan commit:` equals the delta's;
  - "Coverage" lists every decision whose verdict is `gap` in the delta
    exactly once, and no decision that is not a gap there;
  - each covered decision names a spec, or is `parked` with a note;
  - every package in "Packages, in order" has a state (planned, open,
    started, done), a blast-radius verdict once its spec is written, and at
    least one decision in "Coverage" unless it is done;
  - the spec of every package that is `open` or `started` exists beside the
    initiative (a `done` one may have been moved), names its initiative, mentions every decision the coverage
    table assigns to it, and mentions no decision the delta does not hold;
  - each spec is a full spec, not a stub: it has the ten numbered sections
    in order, none of them empty, a `Validation` list with numbered items,
    and no placeholder left over from the template.

Reports the count of `Fork:` and `Open question:` lines still open; those
are not problems.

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
SECTION = re.compile(r"^## (\d+)\. (.*)$")
VALIDATION = re.compile(r"^#{3,4} Validation\s*$")
OPEN_MARK = re.compile(r"^\s*(?:>\s*)?\**(Fork|Open question):", re.M)
PLACEHOLDER = re.compile(r"<(?:The outcome, as a state|7-character SHA|stem of another spec|stems, or none|what this spec changes|what is chosen|what is not known)")
SECTIONS = [
    "User Narrative",
    "Philosophy and Key Principles",
    "Domain Model",
    "Scope & Boundaries",
    "Key Concepts",
    "Integration Points",
    "APIs and Contracts",
    "Schema and Implementation",
    "Alerting, Observability, and Success Metrics",
    "Gotchas and Constraints",
]
STATES = ("planned", "open", "started", "done")
VERDICTS = ("proceed", "review recommended", "review required")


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


def spec_problems(name, text):
    """Problems that make a spec less than a full ten-section spec."""
    problems, found, current = [], [], None
    for line in text.splitlines():
        heading = SECTION.match(line)
        if heading:
            current = [int(heading.group(1)), heading.group(2).strip(), [], False]
            found.append(current)
        elif line.startswith("## "):
            current = None
        elif current is not None:
            if VALIDATION.match(line):
                current[3] = True
            if line.strip():
                current[2].append(line)
    titles = [(number, title) for number, title, _, _ in found]
    expected = list(enumerate(SECTIONS, 1))
    if titles != expected:
        for number, title in expected:
            if (number, title) not in titles:
                problems.append(f"{name}: has no '## {number}. {title}' section")
        if not any("has no" in problem for problem in problems):
            problems.append(f"{name}: the ten sections are not in order, or one is repeated")
    for number, title, body, _ in found:
        if not body:
            problems.append(f"{name}: '## {number}. {title}' is empty: write the content or 'N/A: <reason>'")
    holder = next((entry for entry in found if entry[3]), None)
    if not holder:
        problems.append(f"{name}: has no 'Validation' list under section 9")
    else:
        if holder[0] != 9:
            problems.append(f"{name}: the 'Validation' list belongs under section 9, found under section {holder[0]}")
        start = next(index for index, line in enumerate(holder[2]) if VALIDATION.match(line))
        if not NUMBERED.search("\n".join(holder[2][start + 1:])):
            problems.append(f"{name}: 'Validation' has no numbered item")
    if PLACEHOLDER.search(text):
        problems.append(f"{name}: still holds placeholder text from the template")
    return problems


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
            problems.append(f"line {number}: {ident} needs a spec stem in backticks or 'parked', found '{target}'")
    for ident in sorted(gaps - set(seen)):
        problems.append(f"{ident} is a gap in the delta but is not in 'Coverage'")

    states = {}
    for number, cells in table_rows(initiative, "packages"):
        stem = STEM.fullmatch(cells[1]) if len(cells) > 1 else None
        if not stem:
            problems.append(f"line {number}: the Spec column needs a stem in backticks")
            continue
        state = cells[-1].lower()
        states[stem.group(1)] = state
        if state not in STATES:
            problems.append(f"line {number}: state '{cells[-1]}' is not planned, open, started or done")
        verdict = cells[-2].lower() if len(cells) > 3 else ""
        if state != "planned" and verdict not in VERDICTS:
            problems.append(f"line {number}: `{stem.group(1)}` needs a blast radius of proceed, review recommended or review required")
        if stem.group(1) not in assigned and state != "done":
            problems.append(f"line {number}: `{stem.group(1)}` closes no decision in 'Coverage'")
            assigned.setdefault(stem.group(1), [])
    for stem in sorted(set(assigned) - set(states)):
        problems.append(f"`{stem}` is in 'Coverage' but not in 'Packages, in order'")

    written, still_open = 0, 0
    for stem, decisions in sorted(assigned.items()):
        path = initiative_path.parent / f"{stem}.md"
        if not path.is_file():
            if states.get(stem) not in ("planned", "done"):
                problems.append(f"{path.name} does not exist beside the initiative")
            continue
        written += 1
        text = path.read_text(encoding="utf-8")
        fields = frontmatter(text)
        if fields.get("initiative") != name:
            problems.append(f"{path.name}: frontmatter needs 'initiative: {name}'")
        if fields.get("kind") == "request-for-spec":
            problems.append(f"{path.name}: is a request-for-spec stub: this skill writes the full spec")
        for ident in decisions:
            if not re.search(rf"\b{re.escape(ident)}\b", text):
                problems.append(f"{path.name}: does not mention {ident}, which 'Coverage' assigns to it")
        for ident in sorted(set(DECISION_REF.findall(text)) - known):
            problems.append(f"{path.name}: {ident} is not a decision in the delta")
        problems.extend(spec_problems(path.name, text))
        still_open += len(OPEN_MARK.findall(text))

    return problems, len(gaps), len(seen), len(assigned), written, still_open


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("initiative", type=Path)
    parser.add_argument("--delta", type=Path, required=True, help="the delta file the plan rests on")
    options = parser.parse_args()

    problems, gaps, covered, packages, written, still_open = check(
        options.initiative,
        options.initiative.read_text(encoding="utf-8"),
        options.delta.read_text(encoding="utf-8"),
    )
    for problem in problems:
        print(problem)
    print(
        f"gaps in the delta: {gaps}; covered: {covered}; packages: {packages}; specs written: {written}; "
        f"forks and open questions: {still_open}; problems: {len(problems)}"
    )
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
