"""Lint each skill's frontmatter for the reads every CLI agrees on.

The rule: a name matching ^[a-z0-9]+(-[a-z0-9]+)*$ of at most 64 characters, and a
description of at most 1024 characters. A plain (unquoted) YAML scalar ends at " #", which starts a comment, and a
": " inside it or a leading indicator character makes the line something other than one string, so a CLI that
parses the block reads a shorter or different description than the file shows. The lint refuses those plain
scalars; a quoted value passes when its closing quote ends the line.

Usage: $PYTHON -I ci/check_skill_frontmatter.py [SKILL.md ...]; with no argument it reads every SKILL.md of this
checkout (skills*/*/ of the source layout, plugins/*/skills/*/ in a published one).
Exit 0 when every file passes, 1 with one line per violation.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

NAME = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
NAME_MAX = 64
DESCRIPTION_MAX = 1024
# YAML 1.2 indicator characters that cannot begin a plain scalar.
INDICATORS = tuple("-?:,[]{}#&*!|>'\"%@`")


def scalar(value: str) -> tuple[str | None, str | None]:
    """(the string a YAML reader takes from one frontmatter value, or None; the reason it is refused, or None)."""
    if value[:1] in ("'", '"'):
        quote = value[0]
        if len(value) < 2 or not value.endswith(quote):
            return None, "the quoted value does not close at the end of its line"
        inner = value[1:-1]
        if quote == "'":
            if re.search(r"(?<!')'(?!')", inner.replace("''", "")):
                return None, "a single quote inside a single-quoted value is not doubled"
            return inner.replace("''", "'"), None
        if re.search(r'(?<!\\)"', inner):
            return None, "an unescaped double quote inside a double-quoted value"
        return inner, None
    if value.startswith(INDICATORS):
        return None, f"a plain value cannot start with {value[0]!r}; quote it"
    if " #" in value:
        return None, 'a plain value ends at " #", where a comment starts; quote it'
    if ": " in value or value.endswith(":"):
        return None, 'a plain value cannot hold ": "; quote it'
    return value, None


def violations(path: Path, text: str) -> list[str]:
    """Every frontmatter violation of one SKILL.md, as "PATH: reason" lines."""
    lines = text.splitlines()
    if not lines or lines[0] != "---" or "---" not in lines[1:]:
        return [f"{path}: no frontmatter block between --- lines"]
    block = lines[1 : lines.index("---", 1)]
    fields: dict[str, str] = {}
    found: list[str] = []
    for line in block:
        key, sep, value = line.partition(":")
        if not sep or not re.fullmatch(r"[a-z][a-z0-9_-]*", key):
            found.append(f"{path}: frontmatter line {line[:60]!r} is not KEY: VALUE on one line")
            continue
        if key in fields:
            found.append(f"{path}: {key} appears twice")
        fields[key] = value.strip()
    for key in ("name", "description"):
        if key not in fields:
            found.append(f"{path}: frontmatter has no {key}")
            continue
        read, reason = scalar(fields[key])
        if reason is not None:
            found.append(f"{path}: {key}: {reason}")
            continue
        if read is None or not read:
            found.append(f"{path}: {key} is empty")
        elif key == "name" and (not NAME.match(read) or len(read) > NAME_MAX):
            found.append(f"{path}: name {read!r} breaks ^[a-z0-9]+(-[a-z0-9]+)*$ or exceeds {NAME_MAX} characters")
        elif key == "description" and len(read) > DESCRIPTION_MAX:
            found.append(f"{path}: description holds {len(read)} characters; the limit is {DESCRIPTION_MAX}")
    return found


def tracked() -> list[Path]:
    """Every SKILL.md of this checkout: the source layout when it is present, the published plugin layout otherwise."""
    root = Path(__file__).resolve().parents[1]
    source = root / "agent-config"
    if source.is_dir():
        return sorted(source.glob("skills*/*/SKILL.md"))
    return sorted(root.glob("plugins/*/skills/*/SKILL.md"))


def main(argv: list[str]) -> int:
    paths = [Path(arg) for arg in argv] or tracked()
    if not paths:
        print("check_skill_frontmatter: no SKILL.md to read", file=sys.stderr)
        return 1
    found = [line for path in paths for line in violations(path, path.read_text(encoding="utf-8"))]
    for line in found:
        print(line)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
