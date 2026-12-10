"""Resolve every relative Markdown link under the skill trees.

A skill names its references and scripts by relative link, and a CLI that loads the skill follows the link from the
file that holds it. A link whose target moved or was never written leaves the step that cites it without its
procedure. The check reads each Markdown file of the skill trees and fails on
a link target that does not exist beside it.

Outside the check: links with a scheme (https:, mailto:) or to an anchor alone, links inside fenced code blocks
(templates and examples), targets that hold a placeholder in angle brackets, the vendored guides under
skills/aws/services, and test fixtures (a fixture may carry a dead link on purpose).

Usage: $PYTHON -I ci/check_skill_links.py [FILE.md ...]; with no argument it reads the skill trees of this
checkout (the skills and skills-claude trees of the source layout, plugins/ in a published one).
Exit 0 when every link resolves, 1 with one "PATH:LINE: target" line per dead link.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

LINK = re.compile(r"\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
SCHEME = re.compile(r"^[a-zA-Z][a-zA-Z0-9+.-]*:")
SKIPPED_PARTS = ("fixtures",)
VENDORED = ("skills", "aws", "services")


def dead_links(path: Path, text: str) -> list[str]:
    """Every relative link of one Markdown file whose target is absent, as "PATH:LINE: target" lines."""
    found: list[str] = []
    fenced = False
    for number, line in enumerate(text.splitlines(), 1):
        if line.lstrip().startswith(("```", "~~~")):
            fenced = not fenced
            continue
        if fenced:
            continue
        for target in LINK.findall(line):
            if SCHEME.match(target) or target.startswith("#") or "<" in target:
                continue
            file_part = target.split("#", 1)[0]
            if file_part.startswith("/") or (file_part and not (path.parent / file_part).exists()):
                found.append(f"{path}:{number}: {target}")
    return found


def tracked() -> list[Path]:
    checkout = Path(__file__).resolve().parents[1]
    root = checkout / "agent-config"
    trees: tuple[str, ...] = ("skills", "skills-claude")
    if not root.is_dir():
        root, trees = checkout, ("plugins",)
    paths: list[Path] = []
    for tree in trees:
        for path in sorted((root / tree).rglob("*.md")):
            parts = path.relative_to(root).parts
            if parts[:3] == VENDORED or any(part in SKIPPED_PARTS for part in parts):
                continue
            paths.append(path)
    return paths


def main(argv: list[str]) -> int:
    paths = [Path(arg) for arg in argv] or tracked()
    if not paths:
        print("check_skill_links: no Markdown file to read", file=sys.stderr)
        return 1
    found = [line for path in paths for line in dead_links(path, path.read_text(encoding="utf-8"))]
    for line in found:
        print(line)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
