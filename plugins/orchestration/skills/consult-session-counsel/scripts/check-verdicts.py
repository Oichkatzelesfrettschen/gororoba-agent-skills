#!/usr/bin/env python3
"""Check that a counsel's report rules on every finding exactly once, with evidence.

Usage: $PYTHON -I check-verdicts.py FINDINGS REPORT

FINDINGS is the file given to build-packet.py --findings: each finding opens with a heading 'F<number>'. REPORT is
the counsel's answer. A ruling is a table row whose first cell is a finding id, whose second cell begins with
confirmed, falsified or undecided, and whose third cell (the evidence) is not empty. The check prints one line per
finding (id, ruling, evidence) and fails on a finding with no ruling, with two rulings, with a ruling outside the
three words or with an empty evidence cell, and on a ruling for an id FINDINGS does not hold. It also requires the
'New findings' section after the last ruling and a VERDICT line after both, so a report cut short before its verdict
fails; a verdict-shaped line inside the new findings of a cut report still passes. A ruling is
read only from a table row that opens with a pipe and holds the bare id in its first cell.

The check reads the form of the report. Whether a ruling is right is settled by opening its evidence.

Exit status: 0 complete; 1 one line per defect on stderr; 2 usage or an unreadable file.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

RULINGS = ("confirmed", "falsified", "undecided")
HEADING = re.compile(r"(?m)^#{1,6}\s+(F\d+)\b")
ROW = re.compile(r"^\|\s*\**\x60?(F\d+)\x60?\**\s*\|(.*)$")
EMPTY = re.compile(r"^[\s\-–—.*_\[\](){}]*$|^(?:n/?a|none|tbd|todo)\W*$", re.I)
MARKUP = r"[\s*_\x60]*"
NEW = re.compile(r"(?i)^\W*new findings\b")
VERDICT = re.compile(rf"(?i)^{MARKUP}VERDICT{MARKUP}:{MARKUP}(?:proceed after fixes|proceed|stop)\b")


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print("usage: check-verdicts.py FINDINGS REPORT", file=sys.stderr)
        return 2
    try:
        findings = Path(argv[1]).read_text(encoding="utf-8", errors="replace")
        report = Path(argv[2]).read_text(encoding="utf-8", errors="replace")
    except OSError as error:
        print(f"check-verdicts: cannot read {error.filename}: {error.strerror}", file=sys.stderr)
        return 2
    wanted = list(dict.fromkeys(HEADING.findall(findings)))
    if not wanted:
        print(f"check-verdicts: {argv[1]} names no finding", file=sys.stderr)
        return 2

    rulings: dict[str, list[tuple[str, str]]] = {}
    last_row = -1
    for number, line in enumerate(report.splitlines()):
        match = ROW.match(line.strip())
        if not match:
            continue
        last_row = number
        cells = [c.strip() for c in re.split(r"(?<!\\)\|", match.group(2))]
        ruling = re.sub(r"[*\x60_]", "", cells[0]).strip().lower() if cells else ""
        evidence = re.sub(r"[*\x60_]", "", cells[1]).strip() if len(cells) > 1 else ""
        rulings.setdefault(match.group(1), []).append((ruling, evidence))

    defects: list[str] = []
    for ident in wanted:
        rows = rulings.get(ident, [])
        if not rows:
            defects.append(f"{ident}: no ruling")
            continue
        if len(rows) > 1:
            defects.append(f"{ident}: {len(rows)} rulings")
        ruling, evidence = rows[0]
        word = next((r for r in RULINGS if ruling.startswith(r)), None)
        if word is None:
            defects.append(f"{ident}: ruling '{ruling}' is none of {', '.join(RULINGS)}")
        if EMPTY.match(evidence):
            defects.append(f"{ident}: empty evidence")
        print(f"{ident}\t{word or '?'}\t{evidence}")
    for ident in rulings:
        if ident not in wanted:
            defects.append(f"{ident}: a ruling for a finding the findings file does not hold")
    # The order is the table, the new findings, the verdict: a report cut short loses its tail first.
    lines = report.splitlines()
    new_at = next((n for n, line in enumerate(lines) if NEW.match(line)), -1)
    verdict_at = max((n for n, line in enumerate(lines) if VERDICT.match(line)), default=-1)
    if new_at < 0:
        defects.append("report: no 'New findings' section")
    elif new_at < last_row:
        defects.append("report: the 'New findings' section precedes a ruling")
    if verdict_at < 0:
        defects.append("report: no closing VERDICT line")
    elif verdict_at < max(new_at, last_row):
        defects.append("report: the VERDICT line is not the close of the report")
    for defect in defects:
        print(f"check-verdicts: {defect}", file=sys.stderr)
    return 1 if defects else 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
