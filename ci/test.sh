#!/bin/sh
# Parses every JSON manifest and runs the offline tests the skills carry. They need sh, git, jq and python3; the
# tmux-runner test also needs bash and reports "not run" without it.
set -eu

root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd -P)
cd "$root"
PYTHON=${PYTHON:-python3}

for manifest in .claude-plugin/marketplace.json plugins/*/.claude-plugin/plugin.json; do
	"$PYTHON" -m json.tool "$manifest" >/dev/null
done
for t in plugins/*/skills/*/tests/test_*.sh; do
	case $t in
	*/test_run_in_tmux.sh)
		command -v bash >/dev/null 2>&1 || { echo "not run: $t (bash is missing)"; continue; }
		;;
	esac
	sh "$t"
done
for t in plugins/*/skills/*/tests/test_*.py; do
	"$PYTHON" -B "$t"
done
echo "ok: manifests and offline tests"
