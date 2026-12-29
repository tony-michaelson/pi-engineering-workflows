#!/usr/bin/env python3
"""Check an architecture-delta output file against the scan it rests on.

usage: check-delta.py <architecture-delta.md> --scan <architecture.md>

Checks:
  - the `Scan commit:` header is a 40-character SHA equal to the scan's
    `Commit:` header;
  - all 26 item sections are present, in order;
  - every decision line is `- AT<item>.<n> [tag] text`, in its own item's
    section, with a known tag and an ID used once;
  - a decided decision (accepted, chosen, custom) has `As-is:` and
    `Verdict:` lines, and a `gap` verdict also has `Gap:`,
    `Cost of leaving it:` and `Priority:`; a deferred one has `Revisit:`;
  - every scan claim ID named (A<item>.<n>) exists in the scan and is not
    retired there;
  - "Gaps in order" lists every gap decision exactly once and nothing else.

Exits 0 when clean, 1 with one problem per line otherwise. Pending decisions
are counted, not reported as problems. Reads the two files only.
"""

import argparse
import re
import sys
from pathlib import Path

ITEMS = 26
CLAIM_PREFIX = "A"
DECISION_PREFIX = "AT"

TAGS = {"accepted", "chosen", "custom", "deferred", "n/a", "pending"}
DECIDED = {"accepted", "chosen", "custom"}
VERDICTS = {"met", "gap", "cannot judge"}
PRIORITIES = {"now", "next", "later"}

HEADING = re.compile(r"^## (\d+)\. \S")
OTHER_HEADING = re.compile(r"^## (.*)$")
DECISION = re.compile(rf"^- {DECISION_PREFIX}(\d+)\.(\d+)\b\s*(?:\[([^\]]*)\])?")
DECISION_REF = re.compile(rf"\b{DECISION_PREFIX}(\d+)\.(\d+)\b")
DETAIL = re.compile(r"^\s+([A-Z][A-Za-z -]*?):\s*(.*)$")
CLAIM_REF = re.compile(rf"(?<![\w.]){CLAIM_PREFIX}(\d+)\.(\d+)\b")
SCAN_CLAIM = re.compile(rf"^\s*- {CLAIM_PREFIX}(\d+)\.(\d+)\b(\s+retired\b)?")
SHA_LINE = r"^{}:\s*`?([0-9a-f]{{40}})`?\s*$"
FENCE = re.compile(r"^\s*(```|~~~)")


def scan_claims(text):
    live, retired, in_fence = set(), set(), False
    for line in text.splitlines():
        if FENCE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        found = SCAN_CLAIM.match(line)
        if found:
            claim = f"{CLAIM_PREFIX}{found.group(1)}.{found.group(2)}"
            (retired if found.group(3) else live).add(claim)
    return live, retired


def check(text, live, retired):
    problems, decisions, order = [], {}, []
    item, section, current, in_fence = None, None, None, False
    listed = []

    for number, line in enumerate(text.splitlines(), 1):
        if FENCE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue

        heading = HEADING.match(line)
        other = None if heading else OTHER_HEADING.match(line)
        if heading:
            item, section, current = int(heading.group(1)), None, None
            order.append(item)
            continue
        if other:
            item, section, current = None, other.group(1).strip().lower(), None

        for found in CLAIM_REF.finditer(line):
            claim = f"{CLAIM_PREFIX}{found.group(1)}.{found.group(2)}"
            if claim in retired:
                problems.append(f"line {number}: {claim} is retired in the scan")
            elif claim not in live:
                problems.append(f"line {number}: {claim} is not a claim in the scan")

        if section == "gaps in order" and line.lstrip().startswith("|"):
            for found in DECISION_REF.finditer(line.split("|")[2] if line.count("|") > 2 else ""):
                listed.append((f"{DECISION_PREFIX}{found.group(1)}.{found.group(2)}", number))

        decision = DECISION.match(line)
        if decision:
            ident = f"{DECISION_PREFIX}{decision.group(1)}.{decision.group(2)}"
            tag = decision.group(3)
            if ident in decisions:
                problems.append(f"line {number}: {ident} is already used on line {decisions[ident]['line']}")
                current = None
                continue
            current = {"line": number, "tag": tag, "details": {}}
            decisions[ident] = current
            if tag not in TAGS:
                problems.append(f"line {number}: {ident} needs one tag of {sorted(TAGS)}, found '{tag}'")
            if item is None:
                problems.append(f"line {number}: {ident} is outside any item section")
            elif int(decision.group(1)) != item:
                problems.append(f"line {number}: {ident} is in the section of item {item}")
            continue

        detail = DETAIL.match(line)
        if detail and current is not None:
            current["details"][detail.group(1).strip().lower()] = detail.group(2).strip()
        elif line.strip() and not line.startswith(" "):
            current = None

    expected = list(range(1, ITEMS + 1))
    if order != expected:
        missing = [n for n in expected if n not in order]
        if missing:
            problems.append(f"missing item sections: {missing}")
        else:
            problems.append(f"item sections are out of order or repeated: {order}")

    counts, gaps = {}, set()
    for ident, record in decisions.items():
        tag, details, where = record["tag"], record["details"], f"line {record['line']}: {ident}"
        counts[tag] = counts.get(tag, 0) + 1
        if tag == "deferred" and not details.get("revisit"):
            problems.append(f"{where} is deferred but has no 'Revisit:' line")
        if tag not in DECIDED:
            continue
        if not details.get("as-is"):
            problems.append(f"{where} has no 'As-is:' line")
        verdict = details.get("verdict", "")
        kind = next((v for v in VERDICTS if verdict == v or verdict.startswith(v + " ")), None)
        if kind is None:
            problems.append(f"{where} needs 'Verdict:' starting with one of {sorted(VERDICTS)}, found '{verdict}'")
            continue
        counts[kind] = counts.get(kind, 0) + 1
        if kind == "gap":
            gaps.add(ident)
            for needed in ("gap", "cost of leaving it"):
                if not details.get(needed):
                    problems.append(f"{where} is a gap but has no '{needed.capitalize()}:' line")
            if details.get("priority") not in PRIORITIES:
                problems.append(f"{where} is a gap and needs 'Priority:' of {sorted(PRIORITIES)}")
        elif kind != "cannot judge" and not CLAIM_REF.search(details.get("as-is", "")):
            problems.append(f"{where} is '{kind}' but its 'As-is:' line names no scan claim")

    seen = {}
    for ident, number in listed:
        if ident in seen:
            problems.append(f"line {number}: {ident} is listed twice in 'Gaps in order'")
        seen[ident] = number
        if ident not in gaps:
            problems.append(f"line {number}: {ident} is in 'Gaps in order' but its verdict is not gap")
    for ident in sorted(gaps - set(seen)):
        problems.append(f"{ident} is a gap but is not in 'Gaps in order'")

    return problems, counts


def header(text, name):
    found = re.search(SHA_LINE.format(re.escape(name)), text, re.M)
    return found.group(1) if found else None


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("file", type=Path)
    parser.add_argument("--scan", type=Path, required=True, help="the scan file the delta rests on")
    options = parser.parse_args()

    text = options.file.read_text(encoding="utf-8")
    scan = options.scan.read_text(encoding="utf-8")

    problems = []
    scan_sha, delta_sha = header(scan, "Commit"), header(text, "Scan commit")
    if not scan_sha:
        problems.append(f"{options.scan} has no 'Commit: <40-character SHA>' header: it is not a scan output")
    if not delta_sha:
        problems.append("no 'Scan commit: <40-character SHA>' header line")
    elif scan_sha and scan_sha != delta_sha:
        problems.append(f"'Scan commit:' is {delta_sha[:7]} but the scan is at {scan_sha[:7]}: update the delta against the new scan")

    live, retired = scan_claims(scan)
    found, counts = check(text, live, retired)
    problems += found
    for problem in problems:
        print(problem)
    by_tag = ", ".join(f"{counts[t]} {t}" for t in sorted(TAGS) if counts.get(t))
    by_verdict = ", ".join(f"{counts[v]} {v}" for v in sorted(VERDICTS) if counts.get(v))
    print(f"decisions: {by_tag or 'none'}; verdicts: {by_verdict or 'none'}; problems: {len(problems)}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
