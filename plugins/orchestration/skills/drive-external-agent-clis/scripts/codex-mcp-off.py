#!/usr/bin/env python3
"""Print the codex exec switches that run a reviewer with its MCP servers and connected apps off.

Usage:
  codex-mcp-off.py [--keep NAME ...] [--list-json FILE] [--config FILE]
  codex-mcp-off.py --verify [--keep NAME ...] [--list-json FILE] [--config FILE] -- ARG ...

The first form prints one argument per line (no argument holds a space). Check its status before the launch, since an
empty substitution would start codex with every server on:
  switches=$(codex-mcp-off.py) || exit 2
  codex exec $switches -s read-only ...
`--verify` reads a candidate argument list after `--` as codex-cli 0.175.0 parses it (separated and attached values,
`-c=K=V`, spaces around `=`, a bare `--` ending options) and holds it to an allow-list: an override of a key in the
`mcp_servers`, `apps` or `features` tables equals one of the printed switches, by TOML type and value; a quoted,
bracketed or space-holding key, every `--enable`, and every profile flag (`-p`, `--profile`), which layers another
config file, fail; and the guarded switches sit in one command scope, since a subcommand's `--disable` list replaces
the root's (keep the printed switches together, before or after the subcommand). Every printed switch holds at the
end, a later `-c` key replacing an earlier one. It exits 1 naming each failure.
Server names come from `codex mcp list --json` (or FILE). A server of config.toml takes
`-c mcp_servers.NAME.enabled=false`; a server that a plugin provides also takes `-c mcp_servers.NAME.command="true"`,
since a bare enabled=false there fails with "invalid transport", while the command override on a URL server of
config.toml fails with "url is not supported for stdio". arxiv and zbmath stay on unless --keep names others.
Exit: 0 printed or verified, 1 a switch missing (--verify), 2 usage, input or name error.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path

DEFAULT_KEEP = ("arxiv", "zbmath")
APP_SWITCHES = ["-c", "apps._default.enabled=false", "--disable", "plugins", "--disable", "remote_plugin"]
# A dot would split the -c key path (mcp_servers.a.b), so such a name fails closed.
NAME = re.compile(r"[A-Za-z0-9_-]+")


def server_names(list_json: str | None) -> list[str]:
    text = Path(list_json).read_text(encoding="utf-8") if list_json else listed()
    entries = json.loads(text)
    if not isinstance(entries, list) or not all(
        isinstance(entry, dict) and isinstance(entry.get("name"), str) for entry in entries
    ):
        raise ValueError("the server listing is not a list of objects with a string name")
    names: list[str] = [entry["name"] for entry in entries]
    for name in names:
        if not NAME.fullmatch(name):
            raise ValueError(f"server name {name!r} is outside [A-Za-z0-9_-]")
    return names


def listed() -> str:
    codex = shutil.which("codex")
    if codex is None:
        raise ValueError("codex is not on PATH; pass --list-json FILE")
    # The argument list is fixed; codex resolves from PATH like any operator command.
    return subprocess.run([codex, "mcp", "list", "--json"], check=True, capture_output=True, text=True).stdout  # noqa: S603


def config_names(config: str | None) -> set[str]:
    path = (
        Path(config) if config else Path(os.environ.get("CODEX_HOME") or os.path.expanduser("~/.codex")) / "config.toml"
    )
    with path.open("rb") as handle:
        servers = tomllib.load(handle).get("mcp_servers", {})
    if not isinstance(servers, dict):
        raise ValueError(f"{path}: mcp_servers is not a table")
    return set(servers)


def switches(names: list[str], in_config: set[str], keep: set[str]) -> list[str]:
    out: list[str] = []
    for name in sorted(set(names) - keep):
        if name not in in_config:
            out += ["-c", f'mcp_servers.{name}.command="true"']
        out += ["-c", f"mcp_servers.{name}.enabled=false"]
    return out + APP_SWITCHES


def toml_value(text: str) -> object:
    """A -c value as codex reads it: TOML when it parses, the literal string otherwise."""
    try:
        return tomllib.loads(f"v = {text}")["v"]
    except tomllib.TOMLDecodeError:
        return text


GUARDED = ("mcp_servers", "apps", "features")


def options(argv: list[str]) -> list[tuple[str, str, int]]:
    """Each (flag, value, scope) of -c, --disable, --enable and -p in ARGV, separated or attached, up to a bare --.

    The scope counts the bare words before the flag; a value of another flag counts too, which can only split a scope.
    """
    long_forms = {"--config": "-c", "--disable": "--disable", "--enable": "--enable", "--profile": "-p"}
    pairs: list[tuple[str, str, int]] = []
    scope = 0
    i = 0
    while i < len(argv) and argv[i] != "--":
        arg = argv[i]
        flag: str | None = None
        value: str | None = None
        name, eq, attached = arg.partition("=")
        if name in long_forms:
            flag, value = long_forms[name], attached if eq else None
        elif arg[:2] in ("-c", "-p") and not arg.startswith("--"):
            # clap drops one = after a short flag: -c=K=V reads as -c K=V.
            flag = arg[:2]
            value = arg[3:] if arg[2:3] == "=" else (arg[2:] or None)
        if flag is not None:
            if value is None:
                if i + 1 >= len(argv):
                    pairs.append((flag, "", scope))
                    break
                value = argv[i + 1]
                i += 1
            pairs.append((flag, value, scope))
        elif not arg.startswith("-"):
            scope += 1
        i += 1
    return pairs


def split_override(value: str) -> tuple[str, object]:
    key, _, setting = value.partition("=")
    return key.strip(), toml_value(setting.strip())


def same(a: object, b: object) -> bool:
    return type(a) is type(b) and a == b


def missing(candidate: list[str], wanted: list[str]) -> list[str]:
    """Each failure of CANDIDATE against the allow-list of WANTED, and each switch of WANTED left unheld."""
    allowed = [split_override(wanted[i + 1]) for i in range(0, len(wanted), 2) if wanted[i] == "-c"]
    values: dict[str, object] = {}
    disabled: set[str] = set()
    gaps: list[str] = []
    scopes: set[int] = set()
    for flag, value, scope in options(candidate):
        if flag == "-p":
            gaps.append(f"profile flag -p {value}: it layers a config file the switches do not cover")
        elif flag == "--enable":
            gaps.append(f"--enable {value}: a feature switch outside the printed set")
        elif flag == "--disable":
            disabled.add(value)
            scopes.add(scope)
        elif flag == "-c":
            key, setting = split_override(value)
            if any(mark in key for mark in "\"'[]") or any(ch.isspace() for ch in key):
                gaps.append(f"unevaluable override -c {value}")
            elif key.split(".")[0] in GUARDED:
                scopes.add(scope)
                if not any(k == key and same(v, setting) for k, v in allowed):
                    gaps.append(f"override outside the printed switches: -c {value}")
            values[key] = setting
    if len(scopes) > 1:
        gaps.append("the guarded switches are split across command scopes; keep the printed switches together")
    for i in range(0, len(wanted), 2):
        flag, value = wanted[i], wanted[i + 1]
        if flag == "--disable":
            held = value in disabled
        else:
            key, expected = split_override(value)
            held = key in values and same(values[key], expected)
        if not held:
            gaps.append(f"{flag} {value}")
    return gaps


def main(argv: list[str]) -> int:
    rest: list[str] = []
    if "--" in argv:
        cut = argv.index("--")
        argv, rest = argv[:cut], argv[cut + 1 :]
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--keep", action="append", help="a server left on (default: arxiv and zbmath)")
    parser.add_argument("--list-json", help="the output of codex mcp list --json, in place of running it")
    parser.add_argument("--config", help="the codex config.toml (default: $CODEX_HOME or ~/.codex)")
    parser.add_argument("--verify", action="store_true", help="check the argument list after -- instead of printing")
    args = parser.parse_args(argv)
    try:
        names = server_names(args.list_json)
        wanted = switches(names, config_names(args.config), set(args.keep or DEFAULT_KEEP))
    except (OSError, ValueError, subprocess.CalledProcessError, tomllib.TOMLDecodeError) as error:
        print(f"codex-mcp-off: {error}", file=sys.stderr)
        return 2
    if not args.verify:
        print("\n".join(wanted))
        return 0
    gaps = missing(rest, wanted)
    for gap in gaps:
        print(f"missing or overridden switch: {gap}", file=sys.stderr)
    return 1 if gaps else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
