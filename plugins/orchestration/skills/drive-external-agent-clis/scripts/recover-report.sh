#!/bin/sh
# Recover the final report of the latest codex or agy run into a named file, so a lost report is never paid for twice.
# Usage: recover-report.sh codex|agy OUTPUT [SESSION_FILE]
#   codex: last_agent_message of the newest task_complete event in the newest rollout under ~/.codex/sessions,
#          or in SESSION_FILE.
#   agy:   the largest step payload among the last ten steps of the newest conversation database under
#          ~/.gemini/antigravity-cli/conversations, or of SESSION_FILE, cut from its first Markdown heading to
#          the first control byte (the payload is a protobuf and the report is one string field).
# Exit status: 0 written, 1 nothing found, 2 usage or a missing tool.
set -eu
[ $# -ge 2 ] || { echo "usage: recover-report.sh codex|agy OUTPUT [SESSION_FILE]" >&2; exit 2; }
tool=$1
out=$2
src=${3:-}
need() { command -v "$1" >/dev/null 2>&1 || { echo "recover-report: $1 is missing" >&2; exit 2; }; }
newest() { find "$1" -type f -name "$2" -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2-; }
tmp=$(mktemp)
trap 'rm -f "$tmp" "$tmp.md"' EXIT
case $tmp in *\'*) echo "recover-report: the temporary path holds a quote" >&2; exit 2 ;; esac
case $src in -*) src=./$src ;; esac
case $out in -*) out=./$out ;; esac
trap 'exit 130' INT
trap 'exit 143' TERM
case $tool in
codex)
	need jq
	[ -n "$src" ] || src=$(newest "$HOME/.codex/sessions" 'rollout-*.jsonl')
	[ -n "$src" ] && [ -f "$src" ] || { echo "recover-report: no codex rollout found" >&2; exit 1; }
	jq -rs '[.[] | select(.type == "event_msg" and .payload.type == "task_complete") | .payload.last_agent_message // empty] | last // empty' "$src" >"$tmp"
	;;
agy)
	need sqlite3
	need perl
	[ -n "$src" ] || src=$(newest "$HOME/.gemini/antigravity-cli/conversations" '*.db')
	[ -n "$src" ] && [ -f "$src" ] || { echo "recover-report: no agy conversation found" >&2; exit 1; }
	idx=$(sqlite3 -readonly "$src" 'select idx from (select idx, length(step_payload) n from steps order by idx desc limit 10) order by n desc limit 1')
	[ -n "$idx" ] || { echo "recover-report: no steps in $src" >&2; exit 1; }
	sqlite3 -readonly "$src" "select writefile('$tmp', step_payload) from steps where idx = $idx" >/dev/null
	perl -0777 -ne 'print $1 if /(#{1,6} .*?)[\x00-\x08\x0e-\x1f]/s' "$tmp" >"$tmp.md"
	mv "$tmp.md" "$tmp"
	;;
*)
	echo "recover-report: unknown tool $tool (codex or agy)" >&2
	exit 2
	;;
esac
[ -s "$tmp" ] || { echo "recover-report: the $tool session $src holds no final report" >&2; exit 1; }
cp "$tmp" "$out"
printf 'recover-report: %s bytes from %s into %s\n' "$(wc -c <"$out")" "$src" "$out"
