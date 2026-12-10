#!/usr/bin/env python3
"""Reconcile the skill tool inventories against the host tool registry.

Each skill carries its slice of the registry in
`references/tool-inventory.md` as a `| Package | Runs as | Purpose |`
table.  The registry is the source of truth for which packages exist;
the inventories are the source of truth for which skill owns each one.

The reconciliation is a bijection: every registry package appears in
exactly one inventory row, and every inventory row names a registry
package.  The launcher column stays useful only while it is checked
against the installed machine, so `--check-launchers` resolves each
declared launcher through PATH and reports what is absent.
"""

import argparse
import json
import os
import shutil
import sys
from collections.abc import Iterator
from pathlib import Path

# The skill tree that holds this script: SKILLS/add-repository-quality-checks/scripts/. In a plugin layout
# (plugins/PLUGIN/skills/SKILL) the tree is plugins/, so the inventories of every plugin are read.
_SKILLS = Path(__file__).parent.parent.parent
_IN_PLUGIN = _SKILLS.name == "skills" and _SKILLS.parent.parent.name == "plugins"
DEFAULT_SKILLS = _SKILLS.parent.parent if _IN_PLUGIN else _SKILLS
# A flat tree holds SKILL/references/; a plugin tree, named plugins, holds PLUGIN/skills/SKILL/references/.
FLAT_GLOB = "*/references/tool-inventory.md"
PLUGIN_GLOB = "*/skills/*/references/tool-inventory.md"

PACKAGE_KEYS = ("package", "name", "pkg")


def read_registry(path: Path) -> list[str]:
    """Return the registry package names, in file order."""
    names: list[str] = []
    with open(path, encoding="utf-8") as handle:
        for lineno, line in enumerate(handle, 1):
            line = line.strip()
            if not line:
                continue
            record = json.loads(line)
            # The structured registry carries document records (document,
            # section, table_schema, prose, profile_tool) beside its package
            # rows; only a record_type of "tool" names a package. A record
            # without record_type is the flat legacy form.
            if record.get("record_type", "tool") != "tool":
                continue
            for key in PACKAGE_KEYS:
                if key in record:
                    names.append(str(record[key]))
                    break
            else:
                raise SystemExit(f"{path}:{lineno}: record names no package")
    return names


def read_inventories(skills_root: Path) -> tuple[dict[str, list[tuple[str, str]]], int]:
    """Return {package: [(skill, launcher), ...]} across every inventory."""
    owners: dict[str, list[tuple[str, str]]] = {}
    row_count = 0
    pattern = PLUGIN_GLOB if skills_root.name == "plugins" else FLAT_GLOB
    for inventory in sorted(skills_root.glob(pattern)):
        skill = inventory.parent.parent.name
        for line in inventory.read_text(encoding="utf-8").splitlines():
            if not line.startswith("| "):
                continue
            cells = [cell.strip().strip("`") for cell in line.strip("|").split("|")]
            if len(cells) < 2 or cells[0] == "Package" or not cells[0].strip("-: "):
                continue
            row_count += 1
            owners.setdefault(cells[0], []).append((skill, cells[1]))
    return owners, row_count


def launcher_names(cell: str) -> Iterator[str]:
    """Yield the executable names a "Runs as" cell declares.

    A cell lists one backticked name per launcher, comma separated.  A
    parenthesized note marks a package that ships no launcher of its own
    (a library, a language binding, compiler instrumentation), and those
    resolve through their consumer rather than through PATH.
    """
    for part in cell.split(","):
        name = part.strip().strip("`").strip()
        if name and "(" not in name and ")" not in name:
            yield name


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "--registry",
        type=Path,
        default=os.environ.get("TOOL_REGISTRY"),
        help="the registry file; TOOL_REGISTRY names the default",
    )
    ap.add_argument("--skills-root", type=Path, default=DEFAULT_SKILLS)
    ap.add_argument("--check-launchers", action="store_true", help="resolve each declared launcher through PATH")
    args = ap.parse_args()
    if args.registry is None:
        ap.error("name the registry with --registry FILE or TOOL_REGISTRY")

    registry = read_registry(args.registry)
    owners, row_count = read_inventories(args.skills_root)
    known = set(registry)

    failures: list[str] = []
    if len(registry) != len(known):
        failures.append(f"registry repeats a package name ({len(registry)} lines, {len(known)} unique)")

    for package, entries in sorted(owners.items()):
        if len(entries) > 1:
            skills = ", ".join(skill for skill, _ in entries)
            failures.append(f"{package}: claimed by {len(entries)} skills ({skills})")
        if package not in known:
            failures.append(f"{package}: phantom, absent from the registry")

    for package in sorted(known - set(owners)):
        failures.append(f"{package}: orphaned, owned by no skill")

    blank = [(pkg, skill) for pkg, entries in owners.items() for skill, launcher in entries if not launcher]
    for package, skill in sorted(blank):
        # A library or language binding runs as nothing; the generator
        # writes a marker so an empty cell stays distinguishable from an
        # unfilled one.
        failures.append(f"{package} ({skill}): launcher cell empty")

    print(f"unique packages:  {len(known):5d}")
    print(f"owned packages:   {len(owners):5d}")
    print(f"inventory rows:   {row_count:5d}")
    print(f"orphans:          {len(known - set(owners)):5d}")
    print(f"phantoms:         {len(set(owners) - known):5d}")
    print(f"duplicate owners: {sum(1 for e in owners.values() if len(e) > 1):5d}")

    if args.check_launchers:
        missing: list[tuple[str, str]] = []
        for package, entries in sorted(owners.items()):
            for _, launcher in entries:
                for name in launcher_names(launcher):
                    if not shutil.which(name):
                        missing.append((package, name))
        print(f"launchers absent: {len(missing):5d}")
        for package, name in missing:
            print(f"        {package}: {name} unresolved on PATH")

    if failures:
        print("FAIL  tool-inventory reconciliation")
        for line in failures:
            print(f"        {line}")
        return 1
    print("OK    tool-inventory reconciliation: bijection registry <-> inventories")
    return 0


if __name__ == "__main__":
    sys.exit(main())
