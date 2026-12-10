#!/bin/sh
# Tests of validate_tool_inventories.py: which references/tool-inventory.md files it reads in a flat skill tree,
# through a symbolic link to a skill directory, and in a plugin tree, and that an unowned registry package fails.
set -eu

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd -P)
script=$here/../scripts/validate_tool_inventories.py
PYTHON=${PYTHON:-python3}
work=$(mktemp -d "${TMPDIR:-/tmp}/inventory-test.XXXXXX")
trap 'rm -r -- "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
fail() { echo "FAIL: $1" >&2; exit 1; }
checks=0

inventory() {
	mkdir -p "$1/references"
	printf '| Package | Runs as |\n|---|---|\n| %s | %s |\n' "$2" "$2" >"$1/references/tool-inventory.md"
}
rows() { awk '/^inventory rows:/ { print $3 }' "$work/out"; }
expect_rows() {
	checks=$((checks + 1))
	[ "$status" -eq 0 ] || fail "$2: exit $status: $(cat "$work/out")"
	[ "$(rows)" = "$1" ] || fail "$2: $(rows) rows, expected $1"
}
run() {
	status=0
	"$PYTHON" "$@" >"$work/out" 2>&1 || status=$?
}

printf '{"package": "one"}\n{"package": "two"}\n' >"$work/registry"

# A flat tree: one skill directory, one skill reached through a symbolic link, and a nested skills tree that is
# no skill of this root.
inventory "$work/flat/a" one
inventory "$work/real/b" two
ln -s "$work/real/b" "$work/flat/b"
inventory "$work/flat/c/skills/d" trap
run "$script" --registry "$work/registry" --skills-root "$work/flat"
expect_rows 2 'a flat tree with a linked skill and a nested skills tree'

# A plugin tree: every plugin's skills, and no inventory at another depth.
inventory "$work/plugins/p1/skills/a" one
inventory "$work/plugins/p2/skills/b" two
inventory "$work/plugins/p1" trap
run "$script" --registry "$work/registry" --skills-root "$work/plugins"
expect_rows 2 'a plugin tree named by --skills-root'

# The default root of a copy inside a plugin tree is that tree.
mkdir -p "$work/plugins/p1/skills/add-repository-quality-checks/scripts"
cp "$script" "$work/plugins/p1/skills/add-repository-quality-checks/scripts/"
run "$work/plugins/p1/skills/add-repository-quality-checks/scripts/validate_tool_inventories.py" --registry "$work/registry"
expect_rows 2 'the default root inside a plugin tree'

# Known-bad: a registry package that no inventory owns.
printf '{"package": "three"}\n' >>"$work/registry"
run "$script" --registry "$work/registry" --skills-root "$work/flat"
checks=$((checks + 1))
[ "$status" -eq 1 ] || fail "an orphaned package: exit $status, expected 1"

echo "ok: validate_tool_inventories.py, $checks checks"
