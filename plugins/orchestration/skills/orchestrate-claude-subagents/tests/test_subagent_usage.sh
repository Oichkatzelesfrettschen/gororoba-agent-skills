#!/bin/sh
# subagent-usage.sh on one good transcript (a priced row and a total) and on a truncated one (exit 4, no total).
set -eu

command -v jq >/dev/null 2>&1 || { echo "not run: jq is missing" >&2; exit 3; }
here=$(cd "$(dirname "$0")" && pwd)
script=$here/../scripts/subagent-usage.sh
work=$(mktemp -d)
trap 'rm -r -- "$work"' EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }
line='{"requestId":"r1","message":{"model":"claude-sonnet-5-5","usage":{"input_tokens":1000000,"output_tokens":100000}}}'

mkdir -p "$work/good/subagents"
printf '%s\n' "$line" >"$work/good/subagents/agent-a.jsonl"
printf '%s\n' "$line" >"$work/good/subagents/agent-b.jsonl"
sh "$script" "$work/good" >"$work/out" 2>"$work/err" || fail "good transcript: exit $?"
grep -q '^a	claude-sonnet-5-5	1	1000000	0	0	0	100000	3	' "$work/out" || fail "row: $(cat "$work/out")"
grep -q '^b	claude-sonnet-5-5	1	1000000	0	0	0	100000	3	' "$work/out" || fail "second row: $(cat "$work/out")"
grep -q '^total		2	2000000	0	0	0	200000	6.00	' "$work/out" || fail "total: $(cat "$work/out")"

mkdir -p "$work/bad/subagents"
printf '%s\n' "$line" >"$work/bad/subagents/agent-a.jsonl"
printf '{"requestId":"r2","message":{"mod' >"$work/bad/subagents/agent-b.jsonl"
status=0
sh "$script" "$work/bad" >"$work/out" 2>"$work/err" || status=$?
[ "$status" -eq 4 ] || fail "truncated transcript exits $status, expected 4"
if grep -q '^total' "$work/out"; then fail "a total was printed beside an unparsed transcript"; fi
echo "ok: subagent-usage.sh, 6 checks"
