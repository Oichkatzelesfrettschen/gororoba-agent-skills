#!/bin/sh
# run_in_tmux.sh against a stand-in tmux that runs the generated runner in place: a working directory and a log
# path with a space, a failing command whose status must reach the log, and a flag with no value.
set -eu

command -v bash >/dev/null 2>&1 || { echo "not run: bash is missing" >&2; exit 3; }
here=$(cd "$(dirname "$0")" && pwd)
script=$here/../scripts/run_in_tmux.sh
work=$(mktemp -d)
trap 'rm -r -- "$work"' EXIT
mkdir "$work/bin" "$work/a b" "$work/t m p"
cat >"$work/bin/tmux" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"$FAKE_TMUX_CALLS.args"
case $1 in
start-server) exit 0 ;;
has-session) [ -n "${FAKE_TMUX_HAS_SESSION:-}" ] || exit 1 ;;
new-session | new-window)
	# The launcher must hand over the runner as two words, bash and a path: tmux runs one word through sh -c.
	[ -z "${FAKE_TMUX_FAIL:-}" ] || exit 1
	prev=
	last=
	for arg; do
		prev=$last
		last=$arg
	done
	[ "$prev" = bash ] && [ -f "$last" ] || exit 8
	echo "$1" >>"$FAKE_TMUX_CALLS"
	exec bash "$last"
	;;
*) exit 9 ;;
esac
EOF
chmod +x "$work/bin/tmux"

fail() { echo "FAIL: $1" >&2; exit 1; }
FAKE_TMUX_CALLS=$work/calls
export FAKE_TMUX_CALLS
log="$work/a b/job.log"

PATH="$work/bin:$PATH" HOME="$work" TMPDIR="$work/t m p" bash "$script" --session t --cwd "$work/a b" --log "$log" \
	--command 'pwd; exit 7' >"$work/out" 2>&1 || fail "launcher exit with a spaced path: $(cat "$work/out")"
[ -f "$log" ] || fail "no log at a path with a space"
grep -qxF 'exit=7' "$log" || fail "the command's exit status is not in the log"
grep -qxF "$work/a b" "$log" || fail "the command did not run in the spaced directory"
grep -q '^start=' "$log" || fail "start line missing from the log"
grep -q '^done=' "$log" || fail "done line missing from the log"
grep -qxF 'cmd=pwd; exit 7' "$log" || fail "cmd line missing from the log"
[ -z "$(ls -A "$work/t m p")" ] || fail "the runner file outlived its run: $(ls "$work/t m p")"

status=0
PATH="$work/bin:$PATH" HOME="$work" bash "$script" --session t --command true --cwd >"$work/out2" 2>&1 || status=$?
[ "$status" -eq 2 ] || fail "a flag with no value exits $status, expected 2"
grep -qF 'missing value for --cwd' "$work/out2" || fail "no message for a flag with no value"
status=0
PATH="$work/bin:$PATH" HOME="$work" TMPDIR="$work/t m p" FAKE_TMUX_FAIL=1 bash "$script" --session t --cwd "$work/a b" \
	--log "$work/a b/failed.log" --command true >"$work/out3" 2>&1 || status=$?
[ "$status" -eq 1 ] || fail "a failed launch exits $status, expected 1"
[ -z "$(ls -A "$work/t m p")" ] || fail "a failed launch left its runner file"
grep -qxF new-session "$work/calls" || fail "the first launch did not create a session"

PATH="$work/bin:$PATH" HOME="$work" TMPDIR="$work/t m p" FAKE_TMUX_HAS_SESSION=1 bash "$script" --session t \
	--cwd "$work/a b" --log "$work/a b/window.log" --command 'echo in-window' >"$work/out4" 2>&1 ||
	fail "launch into an existing session: $(cat "$work/out4")"
grep -qxF new-window "$work/calls" || fail "an existing session did not get a new window"
grep -qxF in-window "$work/a b/window.log" || fail "the window command did not run"
# A bare -t t would also match a session such as t-other by prefix.
grep -q '^has-session -t =t$' "$work/calls.args" || fail "has-session names the session by prefix"
grep -q '^new-window -t =t: ' "$work/calls.args" || fail "new-window names the session by prefix"
status=0
PATH="$work/bin:$PATH" HOME="$work" TMPDIR="$work/t m p" FAKE_TMUX_HAS_SESSION=1 FAKE_TMUX_FAIL=1 bash "$script" \
	--session t --cwd "$work/a b" --log "$work/a b/failed2.log" --command true >"$work/out5" 2>&1 || status=$?
[ "$status" -eq 1 ] || fail "a failed window launch exits $status, expected 1"
[ -z "$(ls -A "$work/t m p")" ] || fail "a failed window launch left its runner file"
echo "ok: run_in_tmux.sh, 17 checks"
