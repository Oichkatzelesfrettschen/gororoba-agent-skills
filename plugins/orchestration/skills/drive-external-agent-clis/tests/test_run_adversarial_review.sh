#!/bin/sh
# Drive scripts/run-adversarial-review.sh with a stand-in agy through each exit status.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
script=$here/../scripts/run-adversarial-review.sh
# The stand-in agy lists one slug, so a slug or timeout inherited from the caller would change every case.
unset AGY_REVIEW_MODEL AGY_REVIEW_TIMEOUT AGY_RED_TEAM_MODEL AGY_RED_TEAM_TIMEOUT
work=$(mktemp -d)
# git writes its objects read-only, and rm asks before removing those.
trap 'chmod -R u+w "$work"; rm -r "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
mkdir "$work/bin" "$work/target" "$work/out"
echo "a file" >"$work/target/file.txt"
echo "# Brief" >"$work/brief.md"

# The stand-in reads its behavior from FAKE_AGY:
#   ok, fail, empty, blank (an empty response), plain (text that is no envelope), partial (a timeout's envelope),
#   errstatus (status ERROR with exit 0), noresponse (an envelope without a response), touch (edit a file), link (leave a dangling symlink), hook (write a git hook), branchcfg (add the
#   tracking entries a concurrent worktree creation writes), branchpush, branchremote (redirect a branch), aliasnl
#   (an alias whose value gains a newline), mergeopts, wtadd, wtdel (a
#   concurrent worktree creation and removal), binval (an alias
#   value holding byte 0xff), commit (an empty commit), wtcfg (a
#   worktree config key), included (edit an included file), inactive (edit the target of an
#   inactive includeIf), addorigin (append a remote = origin over another remote), broken (an unparseable
#   config), cfgmode (change the config's mode), corecfg (set a core key), valuecfg (change its value),
#   outside (edit an untracked file above the working directory), mode (chmod a file),
#   odd (edit an untracked file with a non-ASCII name): the reader's behavior;
#   noslug, spaces (space-separated models): the models listing;
#   server, nolist (empty), headeronly, tworow (a two-field row), badheader, listfail: the server listing.
cat >"$work/bin/agy" <<'EOF'
#!/bin/sh
[ -z "${AGY_CALL_LOG:-}" ] || echo "$*" >>"$AGY_CALL_LOG"
mode=${FAKE_AGY:-ok}
# envelope STATUS RESPONSE: the JSON object of agy -p --output-format json, RESPONSE a JSON string body.
envelope() {
	printf '{"conversation_id":"c-1","status":"%s","response":"%s","num_turns":1,"usage":{"input_tokens":7,"output_tokens":2,"thinking_tokens":1,"cache_read_tokens":0,"total_tokens":9}}\n' "$1" "$2"
}
report() { envelope SUCCESS '# Report\nfinding\n'; }
case "${1:-}" in
models)
	case $mode in
	noslug) ;;
	spaces) printf 'gemini-helium-medium  Gemini Helium (Medium)\n' ;;
	*) printf 'gemini-helium-medium\tGemini Helium (Medium)\n' ;;
	esac
	printf 'gemini-4-carbon-low\tGemini 4 Carbon (Low)\n'
	exit 0
	;;
mcp)
	case $mode in
	listfail) exit 1 ;;
	nolist) exit 0 ;;
	badheader) printf 'git  stdio  disabled  uvx\n'; exit 0 ;;
	esac
	printf 'NAME  TYPE  STATUS  COMMAND/URL\n'
	case $mode in
	headeronly) ;;
	server) printf 'git  stdio  enabled  uvx\n' ;;
	tworow) printf 'git  enabled\n' ;;
	*) printf 'git  stdio  disabled  uvx\n' ;;
	esac
	exit 0
	;;
esac
case $mode in
fail) echo "quota" >&2; exit 7 ;;
empty) exit 0 ;;
blank) envelope SUCCESS '' ;;
plain) echo "# Report" ;;
partial) envelope ERROR '# Partial\n'; exit 3 ;;
errstatus) envelope ERROR '# Partial\n' ;;
noresponse) echo '{"status":"SUCCESS"}' ;;
touch) echo "edit" >>file.txt; report ;;
link) ln -s no-such-target dangling; report ;;
hook) echo "#!/bin/sh" >"$(cd "$(git rev-parse --git-common-dir)" && pwd)/hooks/post-checkout"; report ;;
outside) echo "more" >>../loose.txt; report ;;
branchcfg) git config branch.other.remote origin; git config branch.other.merge refs/heads/other; report ;;
branchpush) git config branch.other.pushRemote /tmp/elsewhere.git; report ;;
branchremote) git config branch.other.remote /tmp/elsewhere.git; report ;;
aliasnl) git config alias.audit "status
branch.audit.remote=origin"; report ;;
mergeopts) git config branch.other.mergeOptions --ff-only; report ;;
binval) git config alias.bin "$(printf 'x\377c')"; report ;;
wtadd) git worktree add -q -b concurrent "$(cd "$(git rev-parse --git-common-dir)" && pwd)/../../wt-concurrent"; report ;;
wtdel) git worktree remove "$(cd "$(git rev-parse --git-common-dir)" && pwd)/../../wt-concurrent" && git branch -q -D concurrent; report ;;
commit) git -c user.name=t -c user.email=t commit -q --allow-empty -m empty; report ;;
wtcfg) git config --worktree core.hooksPath /dev/null; report ;;
inactive) echo '[core] hooksPath = /elsewhere' >"$(cd "$(git rev-parse --git-common-dir)" && pwd)/other.inc"; report ;;
addorigin) git config --add branch.up.remote origin; report ;;
included) echo '[remote "origin"] url = /elsewhere.git' >"$(cd "$(git rev-parse --git-common-dir)" && pwd)/extra.inc"; report ;;
broken) echo "[broken" >>"$(cd "$(git rev-parse --git-common-dir)" && pwd)/config"; report ;;
cfgmode) chmod 600 "$(cd "$(git rev-parse --git-common-dir)" && pwd)/config"; report ;;
corecfg) git config core.hooksPath /dev/null; report ;;
valuecfg) git config core.hooksPath /changed; report ;;
mode) chmod +x file.txt; report ;;
odd) echo "more" >>"$ODD_NAME"; report ;;
*) report ;;
esac
EOF
chmod +x "$work/bin/agy"
PATH=$work/bin:$PATH
export PATH

failures=0
n=0
# expect NAME WANT MODE: run the script under FAKE_AGY=MODE with a fresh report path and compare its exit status; a
# mismatch prints the script's stderr and its state file, so a failure that does not repeat still names its cause.
expect() {
	n=$((n + 1))
	got=0
	FAKE_AGY=$3 sh "$script" "$work/brief.md" "$work/out/report-$n.md" "$work/target" >/dev/null 2>"$work/err-$n" || got=$?
	if [ "$got" -ne "$2" ]; then
		echo "FAIL $1: exit $got, want $2"
		sed 's/^/  stderr: /' "$work/err-$n"
		if [ -f "$work/out/report-$n.md.state" ]; then
			sed 's/^/  state: /' "$work/out/report-$n.md.state"
		fi
		failures=$((failures + 1))
	fi
}
check() {
	n=$((n + 1))
	if ! "$@"; then
		echo "FAIL check $n: $*"
		failures=$((failures + 1))
	fi
}
expect success 0 ok
check test -s "$work/out/report-1.md"
check test "$(cat "$work/out/report-1.md")" = "# Report
finding"
check test "$(jq -r .conversation_id "$work/out/report-1.md.json")" = c-1
expect space-separated-models 0 spaces
# expect_old NAME VAR VALUE NEW: a variable of the former name, empty or not, stops the run with exit 2 before any agy
# call or output file, and the message names NEW, the variable that replaces it.
expect_old() {
	n=$((n + 1))
	got=0
	env "$2=$3" AGY_CALL_LOG="$work/calls-$n" sh "$script" "$work/brief.md" "$work/out/report-$n.md" "$work/target" \
		>/dev/null 2>"$work/stderr-$n" || got=$?
	if [ "$got" -ne 2 ] || [ -e "$work/calls-$n" ] || ls "$work/out/report-$n.md"* >/dev/null 2>&1 ||
		! grep -q "$4" "$work/stderr-$n"; then
		echo "FAIL $1: exit $got, want 2 with no agy call, no output file and the new name in the message"
		failures=$((failures + 1))
	fi
}
expect_old former-model-variable AGY_RED_TEAM_MODEL gemini-4-neon-high AGY_REVIEW_MODEL
expect_old former-timeout-variable AGY_RED_TEAM_TIMEOUT 40m AGY_REVIEW_TIMEOUT
expect_old former-model-empty AGY_RED_TEAM_MODEL "" AGY_REVIEW_MODEL
expect_old former-timeout-empty AGY_RED_TEAM_TIMEOUT "" AGY_REVIEW_TIMEOUT
# expect_new NAME VAR VALUE ARG: the new variable reaches the agy call.
expect_new() {
	n=$((n + 1))
	got=0
	env "$2=$3" AGY_CALL_LOG="$work/calls-$n" sh "$script" "$work/brief.md" "$work/out/report-$n.md" "$work/target" \
		>/dev/null 2>&1 || got=$?
	if [ "$got" -ne 0 ] || ! grep -q -- "$4" "$work/calls-$n"; then
		echo "FAIL $1: exit $got, want 0 and $4 in the agy call"
		failures=$((failures + 1))
	fi
}
expect_new new-model-variable AGY_REVIEW_MODEL gemini-4-carbon-low "--model gemini-4-carbon-low"
expect_new new-timeout-variable AGY_REVIEW_TIMEOUT 5m "--print-timeout 5m"
expect absent-slug 3 noslug
check test ! -e "$work/out/report-$n.md"
expect enabled-server 3 server
expect empty-server-listing 3 nolist
expect two-field-row 3 tworow
expect headerless-listing 3 badheader
expect listing-command-failure 3 listfail
expect header-only-listing 0 headeronly
expect agy-failure 4 fail
expect empty-report 4 empty
expect blank-response 4 blank
expect output-that-is-no-envelope 4 plain
expect envelope-without-a-response 4 noresponse
expect error-status-with-exit-0 4 errstatus
expect partial-response-of-a-timeout 4 partial
check test "$(cat "$work/out/report-$n.md")" = "# Partial"
# A write of the report that fails part-way leaves a non-empty file, which is not a review.
mkdir "$work/short"
printf '#!/bin/sh\ncase $1 in -j) printf cut; exit 5 ;; esac\nexec "%s" "$@"\n' "$(command -v jq)" >"$work/short/jq"
chmod +x "$work/short/jq"
PATH=$work/short:$PATH
expect report-cut-short 4 ok
PATH=${PATH#"$work/short:"}
expect changed-tree 5 touch
check test -s "$work/out/report-$n.md.state"
echo "a file" >"$work/target/file.txt"
expect dangling-symlink 5 link
rm "$work/target/dangling"
expect mode-change 5 mode
chmod -x "$work/target/file.txt"

# Inside a git work tree: a second edit of an already-modified file, an untracked dangling symlink, an unborn
# HEAD.
if command -v git >/dev/null 2>&1; then
	git -C "$work/target" init -q
	git -C "$work/target" add file.txt
	expect unborn-head-edit 5 touch
	git -C "$work/target" add file.txt
	git -C "$work/target" -c user.name=t -c user.email=t commit -q -m base
	echo "dirty" >>"$work/target/file.txt"
	expect dirty-file-edited-again 5 touch
	expect git-dangling-symlink 5 link
	rm "$work/target/dangling"
	# An untracked file whose name holds a non-ASCII byte pair, a backslash and a space, edited a second time.
	ODD_NAME=$(printf 'caf\303\251 back\\slash.txt')
	export ODD_NAME
	echo "first" >"$work/target/$ODD_NAME"
	expect untracked-odd-name-edited 5 odd
	rm "$work/target/$ODD_NAME"
	expect git-tree-unchanged 0 ok
	# A concurrent session's worktree creation adds a branch section to the shared config; a reader's key is a change.
	# A concurrent session's tracking entries fail the run, and the message names them as the only config change.
	n=$((n + 1))
	got=0
	FAKE_AGY=branchcfg sh "$script" "$work/brief.md" "$work/out/report-$n.md" "$work/target" >/dev/null 2>"$work/err-$n" || got=$?
	if [ "$got" -ne 5 ] || ! grep -q 'branch tracking entries alone' "$work/err-$n"; then
		echo "FAIL concurrent-branch-section: exit $got, want 5 with the tracking message"; failures=$((failures + 1))
	fi
	git -C "$work/target" config --remove-section branch.other
	# A redirected push remote fails the run without that message.
	n=$((n + 1))
	got=0
	FAKE_AGY=branchpush sh "$script" "$work/brief.md" "$work/out/report-$n.md" "$work/target" >/dev/null 2>"$work/err-$n" || got=$?
	if [ "$got" -ne 5 ] || grep -q 'branch tracking entries alone' "$work/err-$n"; then
		echo "FAIL branch-push-remote-message: exit $got, want 5 without the tracking message"; failures=$((failures + 1))
	fi
	git -C "$work/target" config --unset branch.other.pushRemote
	# A real concurrent worktree creation and removal in a repository of one worktree.
	expect concurrent-worktree-add 0 wtadd
	# The removal's branch -D rewrites the config with the same bytes; an mtime in another minute than the rewrite's
	# made the listing differ, so the config's mtime is set years back before it.
	touch -t 202001010000 "$work/target/.git/config"
	expect concurrent-worktree-remove 0 wtdel
	expect branch-remote-elsewhere 5 branchremote
	git -C "$work/target" config branch.other.remote origin
	git -C "$work/target" config alias.audit status
	expect alias-gains-newline 5 aliasnl
	git -C "$work/target" config --unset alias.audit
	expect branch-merge-options 5 mergeopts
	git -C "$work/target" config --unset branch.other.mergeOptions
	expect empty-commit 5 commit
	# A value holding a byte that is invalid UTF-8, read under a UTF-8 locale.
	git -C "$work/target" config alias.bin "$(printf 'x\377b')"
	LC_ALL=C.UTF-8 expect invalid-utf8-value 5 binval
	git -C "$work/target" config --unset alias.bin
	git -C "$work/target" config extensions.worktreeConfig true
	expect worktree-config 5 wtcfg
	git -C "$work/target" config --worktree --unset core.hooksPath
	git -C "$work/target" config --unset extensions.worktreeConfig
	git -C "$work/target" config includeIf.onbranch:other.path other.inc
	: >"$work/target/.git/other.inc"
	expect inactive-include-target 5 inactive
	git -C "$work/target" config --remove-section includeIf.onbranch:other
	git -C "$work/target" config branch.up.remote upstream
	expect appended-origin-override 5 addorigin
	git -C "$work/target" config --remove-section branch.up
	git -C "$work/target" config include.path extra.inc
	: >"$work/target/.git/extra.inc"
	expect included-file-change 5 included
	git -C "$work/target" config --unset include.path
	cp "$work/target/.git/config" "$work/config.good"
	expect unparseable-config 5 broken
	cp "$work/config.good" "$work/target/.git/config"
	chmod 644 "$work/target/.git/config"
	expect config-mode 5 cfgmode
	chmod 644 "$work/target/.git/config"
	expect config-key-change 5 corecfg
	# A changed value under an existing key fails the run without the tracking message.
	n=$((n + 1))
	got=0
	FAKE_AGY=valuecfg sh "$script" "$work/brief.md" "$work/out/report-$n.md" "$work/target" >/dev/null 2>"$work/err-$n" || got=$?
	if [ "$got" -ne 5 ] || grep -q 'branch tracking entries alone' "$work/err-$n"; then
		echo "FAIL config-value-change-message: exit $got, want 5 without the tracking message"; failures=$((failures + 1))
	fi
	git -C "$work/target" config --unset core.hooksPath
	# A linked worktree keeps config and hooks in the common git directory.
	git -C "$work/target" checkout -q -- file.txt
	git -C "$work/target" worktree add -q "$work/linked" -b linked
	n=$((n + 1))
	got=0
	FAKE_AGY=hook sh "$script" "$work/brief.md" "$work/out/report-$n.md" "$work/linked" >/dev/null 2>&1 || got=$?
	[ "$got" -eq 5 ] || { echo "FAIL hook-in-linked-worktree: exit $got, want 5"; failures=$((failures + 1)); }
	# An untracked file outside DIR, inside the same work tree, edited a second time.
	mkdir "$work/target/sub"
	echo "first" >"$work/target/loose.txt"
	n=$((n + 1))
	got=0
	FAKE_AGY=outside sh "$script" "$work/brief.md" "$work/out/report-$n.md" "$work/target/sub" >/dev/null 2>&1 || got=$?
	[ "$got" -eq 5 ] || { echo "FAIL untracked-edit-above-dir: exit $got, want 5"; failures=$((failures + 1)); }
else
	echo "SKIP git cases: git is missing"
fi

# No output path is overwritten: the report, its .json, its .err and its .state each stop the run.
for suffix in "" .json .err .state; do
	n=$((n + 1))
	: >"$work/out/taken.md$suffix"
	got=0
	FAKE_AGY=ok sh "$script" "$work/brief.md" "$work/out/taken.md" "$work/target" >/dev/null 2>&1 || got=$?
	[ "$got" -eq 3 ] || { echo "FAIL existing-output$suffix: exit $got, want 3"; failures=$((failures + 1)); }
	rm "$work/out/taken.md$suffix"
done
# A report path that is a dangling symlink stops the run.
n=$((n + 1))
ln -s "$work/out/nowhere" "$work/out/link.md"
got=0
FAKE_AGY=ok sh "$script" "$work/brief.md" "$work/out/link.md" "$work/target" >/dev/null 2>&1 || got=$?
[ "$got" -eq 3 ] || { echo "FAIL symlink-report: exit $got, want 3"; failures=$((failures + 1)); }
# A missing brief, a directory as brief and a missing report directory are usage errors.
for args in "$work/no-brief.md $work/out/x.md" "$work/target $work/out/x.md" "$work/brief.md $work/no-dir/x.md"; do
	n=$((n + 1))
	got=0
	# shellcheck disable=SC2086
	sh "$script" $args "$work/target" >/dev/null 2>&1 || got=$?
	[ "$got" -eq 2 ] || { echo "FAIL usage ($args): exit $got, want 2"; failures=$((failures + 1)); }
done

[ "$failures" -eq 0 ] || { echo "$failures of $n cases failed"; exit 1; }
echo "PASS run-adversarial-review: $n cases"
