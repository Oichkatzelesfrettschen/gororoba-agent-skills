#!/bin/sh
# build-packet.py and check-verdicts.py on the two fixture sessions: the packet's form, each redaction class, the
# budget ladder and its refusal, each usage refusal, and each defect of a verdict report.
set -eu

PYTHON=${PYTHON:-python3}
here=$(cd "$(dirname "$0")" && pwd)
build=$here/../scripts/build-packet.py
check=$here/../scripts/check-verdicts.py
fix=$here/fixtures
work=$(mktemp -d)
trap 'rm -r -- "$work"' EXIT
checks=0
fail() { echo "FAIL: $1" >&2; exit 1; }
ok() { checks=$((checks + 1)); }
# expect STATUS LABEL COMMAND...: the command exits with STATUS.
expect() {
	want=$1
	label=$2
	shift 2
	status=0
	"$@" >"$work/out" 2>"$work/err" || status=$?
	[ "$status" -eq "$want" ] || fail "$label: exit $status, expected $want: $(cat "$work/err")"
	ok
}
has() { grep -qF -- "$2" "$1" || fail "$3: '$2' is absent from $1"; ok; }
lacks() { if grep -qF -- "$2" "$1"; then fail "$3: '$2' is present in $1"; fi; ok; }
repeat() { awk -v s="$1" -v n="$2" 'BEGIN { for (i = 0; i < n; i++) printf "%s", s }'; }

# The packet's form, on both fixtures.
for name in known-bad known-good; do
	expect 0 "$name builds" "$PYTHON" -I "$build" --moment done --session "$fix/$name/session.jsonl" \
		--out "$work/$name.md" --manifest "$work/$name.json" --home /nonexistent
	has "$work/$name.md" '[#1] user, text:' "$name"
	has "$work/$name.md" 'agent, call Bash:' "$name"
	has "$work/$name.md" 'tool, result Bash:' "$name"
	has "$work/$name.md" '----- END SESSION ' "$name"
	has "$work/$name.md" 'VERDICT: proceed' "$name"
	has "$work/$name.json" '"format": "counsel-packet/1"' "$name"
done
has "$work/known-bad.md" 'Judge from the packet alone' "packet-only scope"
has "$work/known-bad.json" '"tree_readable": false' "packet-only manifest"
expect 0 "tree-readable build" "$PYTHON" -I "$build" --moment done --session "$fix/known-bad/session.jsonl" \
	--out "$work/tree.md" --manifest "$work/tree.json" --home /nonexistent --tree-readable
has "$work/tree.md" 'You may read its files' "tree-readable scope"
lacks "$work/tree.md" 'Judge from the packet alone' "tree-readable scope"
has "$work/tree.json" '"tree_readable": true' "tree-readable manifest"
has "$work/known-bad.json" '"entries": 19' "known-bad entry count"
has "$work/known-good.json" '"entries": 20' "known-good entry count"
# The same input gives the same bytes.
expect 0 "second build" "$PYTHON" -I "$build" --moment done --session "$fix/known-bad/session.jsonl" \
	--out "$work/again.md" --manifest "$work/again.json" --home /nonexistent
cmp -s "$work/known-bad.md" "$work/again.md" || fail "two builds of one input differ"
ok
# An output path that exists is refused, and the first packet keeps its bytes.
expect 2 "existing output" "$PYTHON" -I "$build" --moment done --session "$fix/known-good/session.jsonl" \
	--out "$work/again.md" --manifest "$work/new.json"
cmp -s "$work/known-bad.md" "$work/again.md" || fail "a refused build changed the existing packet"
ok

# Each redaction class. The values are assembled here so that no file of the repository holds a token shape.
tok="sk-$(repeat a 24)"
pat="ghp_$(repeat B 32)"
opaque=$(repeat q7 12)
mail="someone@$(printf '%s.%s' example org)"
local_mail="operator@$(printf '%s' buildbox)"
peer=$(printf '%s.%s.%s.%s' 10 20 30 40)
{
	printf 'mail %s and %s from /srv/tester-home/project on labhost-7\n\n' "$mail" "$local_mail"
	printf 'project directory -srv-tester-home-project and code a@b stays\n\n'
	printf 'peer %s and loopback 127.0.0.1 and documentation 192.0.2.9 and version 1.22.333.4444\n\n' "$peer"
	printf 'key %s and %s and password = hunter2hunter2hunter2\n\n' "$tok" "$pat"
	printf 'Authorization: Bearer %sBEARER and AWS_SECRET_ACCESS_KEY=%sAWSKEY\n\n' "$opaque" "$opaque"
	printf 'Authorization: Token shortTOKVAL and PRIVATE_KEY=%sPRIVKEY\n\n' "$opaque"
	printf 'db_password = "correct horse STAPLE" and passwd=shortPW9 and tokenizer=AutoTokenizerFromPretrained\n\n'
	printf 'solo %s and zero net %s and unset 0.0.0.0\n\n' "z@$(printf '%s.%s' example org)" "$(printf '%s.%s.%s.%s' 0 9 8 7)"
	printf -- '-----begin rsa %s key-----\nlowersecretbody\n-----end rsa %s key-----\n\n' private private
	printf -- '-----BEGIN OPENSSH %s KEY-----\nAAAAsecretbody\n-----END OPENSSH %s KEY-----\n\n' PRIVATE PRIVATE
	printf -- '-----BEGIN PGP %s KEY BLOCK-----\nPGPsecretbody\n-----END PGP %s KEY BLOCK-----\n' PRIVATE PRIVATE
} >"$work/dirty.txt"
printf '# hosts\nlabhost-7\t<host>\n' >"$work/redact.tsv"
expect 0 "redaction build" "$PYTHON" -I "$build" --moment stuck --text "$work/dirty.txt" --out "$work/clean.md" \
	--manifest "$work/clean.json" --home /srv/tester-home --redact-file "$work/redact.tsv" \
	--question "why does labhost-7 refuse $mail"
for secret in "$mail" "$local_mail" /srv/tester-home srv-tester-home labhost-7 "$peer" "$tok" "$pat" hunter2 \
	AAAAsecretbody PGPsecretbody BEARER AWSKEY shortTOKVAL PRIVKEY STAPLE shortPW9 'z@' 0.9.8.7 lowersecretbody; do
	lacks "$work/clean.md" "$secret" "redaction"
done
for kept in 127.0.0.1 192.0.2.9 1.22.333.4444 '~/project' '<home>-project' 'a@b stays' '<host>' '<email>' '<ip>' \
	'<secret>' '<private-key>' 'Bearer <secret>' 'AWS_SECRET_ACCESS_KEY=<secret>' 'Token <secret>' \
	'db_password = <secret>' 'passwd=<secret>' 'tokenizer=AutoTokenizerFromPretrained' 'unset 0.0.0.0'; do
	has "$work/clean.md" "$kept" "redaction"
done
for class in email home ipv4 token assigned_secret authorization private_key literal; do
	has "$work/clean.json" "\"$class\":" "redaction count"
done
# A literal inside a tool name is redacted with the entry's label.
printf '%s\n' '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","id":"k1","name":"mcp__labhost-7__read","input":{}}]}}' >"$work/kind.jsonl"
expect 0 "tool-name build" "$PYTHON" -I "$build" --moment plan --session "$work/kind.jsonl" --out "$work/kind.md" \
	--manifest "$work/kind.json" --redact-file "$work/redact.tsv"
lacks "$work/kind.md" labhost-7 "tool-name redaction"
has "$work/kind.md" 'call mcp__<host>__read' "tool-name redaction"
# A shell command inside a tool call is JSON text: its quotes arrive escaped, and the values behind them are redacted.
cmd="export API_KEY=\\\"${opaque}JSONKEY\\\"; mysql --password=\\\"two words JSONPW\\\"; curl -H \\\"Authorization: Bearer ${opaque}JSONBEARER\\\""
printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","id":"j1","name":"Bash","input":{"command":"%s"}}]}}\n' "$cmd" >"$work/escaped.jsonl"
printf '{"type":"user","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"j1","content":"{\\"token\\": \\"%sJSONTOKEN\\"}"}]}}\n' "$opaque" >>"$work/escaped.jsonl"
expect 0 "escaped-quote build" "$PYTHON" -I "$build" --moment plan --session "$work/escaped.jsonl" --out "$work/escaped.md" \
	--manifest "$work/escaped.json" --home /srv/tester-home
for secret in JSONKEY JSONPW JSONBEARER JSONTOKEN; do
	lacks "$work/escaped.md" "$secret" "escaped-quote redaction"
done
has "$work/escaped.md" 'call Bash' "escaped-quote build"
# A message typed while the agent worked is an attachment row: it enters even when an earlier message holds the same
# words, and a notification does not enter.
{
	printf '%s\n' '{"type":"user","message":{"role":"user","content":"first task"}}'
	printf '%s\n' '{"type":"attachment","attachment":{"type":"queued_command","origin":{"kind":"human"},"prompt":"stop after the QUEUEDONCE step"}}'
	printf '%s\n' '{"type":"attachment","attachment":{"type":"queued_command","origin":{"kind":"human"},"prompt":[{"type":"text","text":"ok"}]}}'
	printf '%s\n' '{"type":"attachment","attachment":{"type":"queued_command","origin":{"kind":"task-notification"},"prompt":"NOTIFIED"}}'
	printf '%s\n' '{"type":"attachment","attachment":{"type":"queued_command","origin":{"kind":"human"},"prompt":"first task"}}'
	printf '%s\n' '{"type":"user","message":{"role":"user","content":"a book"}}'
} >"$work/queued.jsonl"
expect 0 "queued-message build" "$PYTHON" -I "$build" --moment plan --session "$work/queued.jsonl" --out "$work/queued.md" \
	--manifest "$work/queued.json" --home /srv/tester-home
has "$work/queued.md" 'stop after the QUEUEDONCE step' "queued message"
has "$work/queued.json" '"entries": 5' "queued entries: the task, three queued messages, the last"
lacks "$work/queued.md" NOTIFIED "notification stays out"
# A top-level image block leaves a marker, and an empty home is refused, since the home class would go unredacted.
printf '%s\n' '{"type":"user","message":{"role":"user","content":[{"type":"image","source":{"type":"base64","data":"QUJD"}},{"type":"text","text":"see the screenshot"}]}}' >"$work/image.jsonl"
expect 0 "image build" "$PYTHON" -I "$build" --moment plan --session "$work/image.jsonl" --out "$work/image.md" \
	--manifest "$work/image.json" --home /srv/tester-home
has "$work/image.md" '[image omitted]' "image marker"
lacks "$work/image.md" QUJD "image marker"
expect 2 "empty home" "$PYTHON" -I "$build" --moment plan --session "$work/image.jsonl" --out "$work/nohome.md" \
	--home ""
[ ! -e "$work/nohome.md" ] || fail "a build without a home path wrote a packet"
ok
# A manifest that cannot be written leaves no packet, and one path cannot serve as both outputs.
expect 2 "manifest in a missing directory" "$PYTHON" -I "$build" --moment plan --session "$work/kind.jsonl" \
	--out "$work/orphan.md" --manifest "$work/absent/m.json"
[ ! -e "$work/orphan.md" ] || fail "a build without its manifest left a packet"
ok
mkdir "$work/sealed"
chmod 500 "$work/sealed"
if [ -w "$work/sealed" ]; then
	echo "not run: the sealed-directory check needs an unprivileged user" >&2
else
	expect 2 "manifest in a read-only directory" "$PYTHON" -I "$build" --moment plan --session "$work/kind.jsonl" \
		--out "$work/orphan2.md" --manifest "$work/sealed/m.json"
	[ ! -e "$work/orphan2.md" ] || fail "a failed manifest write left a packet"
	ok
fi
chmod 700 "$work/sealed"
expect 2 "one path for both outputs" "$PYTHON" -I "$build" --moment plan --session "$work/kind.jsonl" \
	--out "$work/same.md" --manifest "$work/same.md"
[ ! -e "$work/same.md" ] || fail "a refused build wrote a packet"
ok
printf 'no tab here\n' >"$work/badredact.tsv"
expect 2 "redact file without a tab" "$PYTHON" -I "$build" --moment stuck --text "$work/dirty.txt" \
	--out "$work/x1.md" --redact-file "$work/badredact.tsv"
[ ! -e "$work/x1.md" ] || fail "a refused build wrote a packet"
ok

# A truncated transcript writes no packet.
head -c 700 "$fix/known-bad/session.jsonl" >"$work/cut.jsonl"
expect 3 "truncated transcript" "$PYTHON" -I "$build" --moment done --session "$work/cut.jsonl" --out "$work/cut.md"
[ ! -e "$work/cut.md" ] || fail "a truncated transcript wrote a packet"
ok
: >"$work/empty.jsonl"
expect 3 "empty transcript" "$PYTHON" -I "$build" --moment done --session "$work/empty.jsonl" --out "$work/e.md"

# The budget: a long tool result is clipped, then old entries drop, then the build refuses.
listing=$(repeat 'line of the listing. ' 400)
{
	printf '{"type":"user","message":{"role":"user","content":"task: count the lines"}}\n'
	i=0
	while [ "$i" -lt 12 ]; do
		printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"tool_use","id":"c%s","name":"Bash","input":{"command":"seq 1 4000"}}]}}\n' "$i"
		printf '{"type":"user","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"c%s","content":"%s"}]}}\n' "$i" "$listing"
		i=$((i + 1))
	done
	printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"FINAL-ENTRY-MARK the count is 4000"}]}}\n'
} >"$work/long.jsonl"
expect 0 "clipped build" "$PYTHON" -I "$build" --moment done --session "$work/long.jsonl" --out "$work/long.md" \
	--manifest "$work/long.json" --max-bytes 60000
has "$work/long.md" 'bytes elided ...]' "clip marker"
has "$work/long.json" '"entries_dropped": 0' "clip before drop"
expect 0 "dropping build" "$PYTHON" -I "$build" --moment done --session "$work/long.jsonl" --out "$work/drop.md" \
	--manifest "$work/drop.json" --max-bytes 6000
[ "$(wc -c <"$work/drop.md")" -le 6000 ] || fail "the packet exceeds its budget"
ok
has "$work/drop.md" 'elided to fit the budget' "drop marker"
has "$work/drop.md" '[#1] user, text:' "the task survives a drop"
has "$work/drop.md" 'FINAL-ENTRY-MARK' "the newest entry survives a drop"
lacks "$work/drop.json" '"entries_dropped": 0' "drop count"
printf '{"type":"user","message":{"role":"user","content":"%s"}}\n' "$(repeat x 6000)" >"$work/big.jsonl"
expect 4 "budget refusal" "$PYTHON" -I "$build" --moment plan --session "$work/big.jsonl" --out "$work/big.md" \
	--max-bytes 2500
[ ! -e "$work/big.md" ] || fail "a refused budget wrote a packet"
ok
has "$work/err" 'bytes are the frame, the question, the findings and the attachments' "budget refusal names the parts"

# The verdict moment and its findings file.
expect 2 "verdict without findings" "$PYTHON" -I "$build" --moment verdict \
	--session "$fix/known-bad/session.jsonl" --out "$work/v0.md"
expect 2 "findings outside verdict" "$PYTHON" -I "$build" --moment done --findings "$fix/findings.md" \
	--session "$fix/known-bad/session.jsonl" --out "$work/v1.md"
printf 'a finding without its heading\n' >"$work/nofind.md"
expect 2 "findings without an id" "$PYTHON" -I "$build" --moment verdict --findings "$work/nofind.md" \
	--session "$fix/known-bad/session.jsonl" --out "$work/v2.md"
expect 0 "verdict build" "$PYTHON" -I "$build" --moment verdict --findings "$fix/findings.md" \
	--session "$fix/known-bad/session.jsonl" --out "$work/v3.md" --manifest "$work/v3.json" --attach "$fix/findings.md"
has "$work/v3.md" '## Findings to rule on' "verdict packet"
has "$work/v3.md" 'confirmed, falsified or undecided' "verdict contract"
has "$work/v3.json" '"findings": 2' "finding count"
has "$work/v3.json" '"attached": 1' "attachment count"

# check-verdicts.py: one complete report, then one report per defect.
report() { printf '%s\n' "$@" >"$work/report.md"; }
good1='| F1 | confirmed | [#14] precedes [#16] | rerun the suite |'
good2='| **F2** | falsified: the edit exists | [#12] | none |'
report '| id | ruling | evidence | action |' '|---|---|---|---|' "$good1" "$good2" '' 'New findings: none' 'VERDICT: proceed after fixes'
expect 0 "complete report" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
has "$work/out" 'F1	confirmed	[#14] precedes [#16]' "ruling line"
has "$work/out" 'F2	falsified	[#12]' "second ruling line"
report "$good1" 'New findings: none' 'VERDICT: stop'
expect 1 "missing ruling" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
has "$work/err" 'F2: no ruling' "missing ruling"
report "$good1" "$good1" "$good2" 'New findings: none' 'VERDICT: stop'
expect 1 "double ruling" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
has "$work/err" 'F1: 2 rulings' "double ruling"
report '| F1 | plausible | [#3] | x |' "$good2" 'New findings: none' 'VERDICT: stop'
expect 1 "ruling outside the three words" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
has "$work/err" "F1: ruling 'plausible'" "bad ruling"
report '| F1 | confirmed | - | x |' "$good2" 'New findings: none' 'VERDICT: stop'
expect 1 "empty evidence" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
has "$work/err" 'F1: empty evidence' "empty evidence"
report "$good1" "$good2" '| F9 | confirmed | [#2] | x |' 'New findings: none' 'VERDICT: stop'
expect 1 "unknown id" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
has "$work/err" 'F9: a ruling for a finding' "unknown id"
report "$good1" "$good2" 'VERDICT: stop'
expect 1 "no new-findings section" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
report "$good1" "$good2" 'New findings: none'
expect 1 "no closing verdict" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
report "$good1" "$good2" 'New findings: none' '**VERDICT:** proceed'
expect 0 "bold verdict" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
report 'VERDICT: proceed' "$good1" "$good2" 'New findings:'
expect 1 "verdict before a cut tail" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
has "$work/err" 'the VERDICT line is not the close' "verdict position"
report 'New findings: none' "$good1" "$good2" 'VERDICT: proceed'
expect 1 "new findings before the rulings" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
report '| F1 | confirmed | [] | x |' "$good2" 'New findings: none' 'VERDICT: stop'
expect 1 "bracket-only evidence" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
report '| F1 | confirmed | TODO | x |' "$good2" 'New findings: none' 'VERDICT: stop'
expect 1 "placeholder evidence" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
report '| F1 | confirmed | **TODO** | x |' "$good2" 'New findings: none' 'VERDICT: stop'
expect 1 "bold placeholder evidence" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
report "$good1" "$good2" 'New findings: none' 'Verdict: proceed'
expect 0 "verdict in another case" "$PYTHON" -I "$check" "$fix/findings.md" "$work/report.md"
expect 2 "usage" "$PYTHON" -I "$check" "$fix/findings.md"
expect 2 "unreadable report" "$PYTHON" -I "$check" "$fix/findings.md" "$work/absent.md"

echo "ok: consult-session-counsel scripts, $checks checks"
