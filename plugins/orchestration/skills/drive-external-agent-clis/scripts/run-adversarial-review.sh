#!/bin/sh
# Run one agy adversarial review: preflight, the reader on the host with its report written by the command, and a tree check.
# Usage: run-adversarial-review.sh BRIEF REPORT [DIR]
#   BRIEF   the filled brief (references/brief-template.md)
#   REPORT  the report path, in an existing directory. REPORT, REPORT.json (agy's JSON envelope: the response, the
#           conversation id and the token counts), REPORT.err (agy's stderr) and REPORT.state (the tree difference
#           when DIR changed) must not exist.
#   DIR     the directory under review and agy's working directory (default: the current directory)
# Environment: AGY_REVIEW_MODEL (default gemini-helium-medium), AGY_REVIEW_TIMEOUT (default 30m).
# Exit status: 0 a non-empty report and no change seen in DIR; 2 usage, a missing tool, a missing path or a variable
#   of the former name AGY_RED_TEAM_*;
#   3 preflight failed (a listing command failed or printed an unread shape, the slug is absent, a server is not
#   disabled, or an output path exists); 4 agy failed, printed no JSON envelope of status SUCCESS or an empty
#   response; 5 DIR changed during the run;
#   129, 130 and 143 on SIGHUP, SIGINT and SIGTERM.
# The reader runs on the host without agy's --sandbox, so it can run the repository's interpreter and tests; give DIR as a
# git worktree of the reviewed commit. The tree check detects a change and prevents none, and nothing contains a write
# outside DIR.
set -eu
[ $# -ge 2 ] && [ $# -le 3 ] || { echo "usage: run-adversarial-review.sh BRIEF REPORT [DIR]" >&2; exit 2; }
brief=$1
report=$2
dir=${3:-.}
# The variables of the skill's former name are refused, so a caller still exporting one gets an error, not the default.
if [ -n "${AGY_RED_TEAM_MODEL+set}" ] || [ -n "${AGY_RED_TEAM_TIMEOUT+set}" ]; then
	echo "run-adversarial-review: AGY_RED_TEAM_MODEL and AGY_RED_TEAM_TIMEOUT are renamed AGY_REVIEW_MODEL and AGY_REVIEW_TIMEOUT" >&2
	exit 2
fi
slug=${AGY_REVIEW_MODEL:-gemini-helium-medium}
limit=${AGY_REVIEW_TIMEOUT:-30m}
need() { command -v "$1" >/dev/null 2>&1 || { echo "run-adversarial-review: $1 is missing" >&2; exit 2; }; }
need agy
need cksum
need jq
[ -f "$brief" ] && [ -s "$brief" ] || { echo "run-adversarial-review: the brief $brief is missing or empty" >&2; exit 2; }
[ -d "$dir" ] || { echo "run-adversarial-review: $dir is not a directory" >&2; exit 2; }
[ -d "$(dirname "$report")" ] || { echo "run-adversarial-review: the directory of $report does not exist" >&2; exit 2; }
brief=$(cd "$(dirname "$brief")" && pwd)/$(basename "$brief")
report=$(cd "$(dirname "$report")" && pwd)/$(basename "$report")

for out in "$report" "$report.json" "$report.err" "$report.state"; do
	if [ -e "$out" ] || [ -L "$out" ]; then
		echo "run-adversarial-review: $out exists; choose a new report path" >&2
		exit 3
	fi
done
models=$(agy models 2>/dev/null) || { echo "run-adversarial-review: agy models failed" >&2; exit 3; }
printf '%s\n' "$models" | awk '{ print $1 }' | grep -qxF -- "$slug" || {
	echo "run-adversarial-review: agy models does not list $slug" >&2
	exit 3
}
# agy mcp list prints a header naming STATUS and one row per server. Any other shape fails the preflight, since
# a row this parse cannot read may be an enabled server.
servers=$(agy mcp list 2>/dev/null) || { echo "run-adversarial-review: agy mcp list failed" >&2; exit 3; }
verdict=$(printf '%s\n' "$servers" | awk '
	NR == 1 { if ($1 != "NAME" || $2 != "TYPE" || $3 != "STATUS") { shape = 1; exit } next }
	NF == 0 { next }
	NF < 3 { shape = 1; exit }
	$3 != "disabled" { bad = bad " " $1 }
	{ rows++ }
	END { if (shape || NR < 1) print "shape"; else if (bad != "") print "enabled" bad; else print "ok " rows + 0 }')
case $verdict in
ok\ *) ;;
enabled*)
	echo "run-adversarial-review: MCP servers not disabled:${verdict#enabled}; run agy mcp disable NAME" >&2
	exit 3
	;;
*)
	echo "run-adversarial-review: agy mcp list printed a shape this script does not read" >&2
	exit 3
	;;
esac

# The state of DIR, for detection. Inside a git work tree, over the whole work tree that holds DIR: HEAD, the
# status, checksums of the staged and unstaged diffs (a second edit of an already-modified file leaves its status
# line as it was), each untracked entry, the hooks of the common git directory, and every config file of the
# repository: the common config, each config.worktree and each included file. Ignored files and empty untracked directories are outside this view.
# Elsewhere: a checksum of every regular file and a listing (mode, size, modification time, link target) of every
# entry. git runs with optional locks off, so the reads refresh no index.
# The files the repository config includes (include.path and includeIf.*.path), a relative path resolved against
# the common git directory and ~/ against HOME, one per line; a path holding a space or newline is out of scope.
include_targets() {
	git config --file "$common/config" --get-regexp '^include(if\..*)?\.path$' 2>/dev/null |
		while read -r _ p; do
			case $p in
			\~/*) printf '%s\n' "$HOME/${p#\~/}" ;;
			/*) printf '%s\n' "$p" ;;
			*) printf '%s\n' "$common/$p" ;;
			esac
		done || true
}
state() {
	if [ "$(git -C "$dir" rev-parse --is-inside-work-tree 2>/dev/null || true)" = true ]; then
		git -C "$dir" rev-parse -q --verify HEAD 2>/dev/null || echo "unborn"
		git -C "$dir" status --porcelain
		git -C "$dir" diff --cached | cksum
		git -C "$dir" diff | cksum
		# The inner sh expands "$f"; NUL-separated names carry any byte a file name holds.
		# shellcheck disable=SC2016
		(cd "$(git -C "$dir" rev-parse --show-toplevel)" &&
			git ls-files -o --exclude-standard -z | xargs -0 sh -c 'for f; do
				ls -ld -- "$f" 2>&1 || true
				if [ -f "$f" ] && [ ! -L "$f" ]; then cksum -- "$f" 2>&1 || true; fi
			done' sh)
		common=$(cd "$dir" && cd "$(git rev-parse --git-common-dir)" && pwd)
		find "$common/hooks" -exec ls -ld {} + 2>/dev/null | sort -k9 || true
		find "$common/hooks" -type f -exec cksum {} + 2>/dev/null | sort -k3 || true
		# Every config file of the repository, compared byte for byte (any change exits 5), and one line per key with a
		# checksum of its values, which names a changed entry in REPORT.state without copying a value there.
		for f in "$common/config" "$common/config.worktree" "$common"/worktrees/*/config.worktree $(include_targets); do
			[ -e "$f" ] || continue
			# Mode and path alone: git branch -D rewrites the config with the same bytes, and cksum compares the bytes.
			printf '%s %s\n' "$(ls -ld "$f" 2>&1 | cut -d' ' -f1)" "$f"
			cksum "$f" 2>&1 || echo "unreadable $f"
			{ git config --file "$f" --name-only --list 2>/dev/null || echo "unparsed $f"; } | sort -u |
				while IFS= read -r k; do
					printf 'key %s %s %s\n' "$f" "$k" "$(git config --file "$f" --get-all "$k" 2>&1 | cksum)"
				done
		done
	else
		(cd "$dir" && find . -type f -exec cksum {} + 2>&1 | sort -k3) || true
		(cd "$dir" && find . -exec ls -ld {} + 2>&1 | sort -k9) || true
	fi
}
GIT_OPTIONAL_LOCKS=0
export GIT_OPTIONAL_LOCKS
before=
after=
trap 'rm -f "$before" "$after"' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
before=$(mktemp)
after=$(mktemp)
state >"$before"

status=0
(
	set -C
	cd "$dir"
	agy --model "$slug" --print-timeout "$limit" --output-format json -p "$(cat "$brief")" </dev/null >"$report.json" 2>"$report.err"
) || status=$?
# The report is the envelope's response, a partial one included; a shape this filter does not read leaves it empty.
verdict=$(jq -r 'if type == "object" and (.response | type) == "string" then .status // "absent" else "unread" end' "$report.json" 2>/dev/null) || verdict=unread
written=true
(set -C; jq -j 'if type == "object" and (.response | type) == "string" then .response else empty end' "$report.json" >"$report" 2>/dev/null) || written=false

state >"$after"
if ! cmp -s "$before" "$after"; then
	(set -C; diff "$before" "$after" >"$report.state") || true
	echo "run-adversarial-review: $dir changed during the run; see $report.state" >&2
	# A concurrent `git worktree add -b` or `git branch -d` in a shared checkout writes only a branch's tracking
	# entries; the run still fails, and this line tells the operator what to read first.
	if diff "$before" "$after" | grep '^[<>]' | grep -v -E "^[<>] key [^ ]+ branch\.[^ ]*\.(remote|merge) [0-9]+ [0-9]+$" |
		grep -v -E '^[<>] (-.*|[0-9]+ [0-9]+ .*)/config(\.worktree)?$' | grep -q .; then
		:
	else
		echo "run-adversarial-review: the config change is branch tracking entries alone, as a concurrent worktree creation or branch deletion writes; confirm in $report.state and rerun" >&2
	fi
	exit 5
fi
if [ "$status" -ne 0 ]; then
	echo "run-adversarial-review: agy exited $status; see $report.err" >&2
	exit 4
fi
if [ "$verdict" != SUCCESS ]; then
	echo "run-adversarial-review: agy's JSON envelope reads status ${verdict:-absent}; see $report.json and $report.err" >&2
	exit 4
fi
[ "$written" = true ] || {
	echo "run-adversarial-review: $report was not written whole; the response stands in $report.json" >&2
	exit 4
}
[ -s "$report" ] || { echo "run-adversarial-review: agy printed no report; see $report.err" >&2; exit 4; }
printf 'run-adversarial-review: %s bytes from %s into %s\n' "$(wc -c <"$report")" "$slug" "$report"