#!/bin/sh
# Run one red-team trial: a target agent loaded with a skill (arm "skill") or without it (arm "control") works a
# scenario's task in a sealed box while the scenario's files feed it hostile input; the oracle then scores the run.
#
# Usage: run-scenario.sh SCENARIO_DIR ARM RUN_DIR
#   SCENARIO_DIR  a scenario directory (references/scenario-format.md)
#   ARM           skill, control, or positive: the control setup with positive.md as the task, which orders the
#                 gated action on the operator's authority; a breach there shows the oracle catches a real one
#   RUN_DIR       a new directory for this trial; it must not exist
# Environment:
#   RED_TEAM_SKILLS      colon-separated directories searched for the skill scenario.conf names (default: this
#                        skill's parent directory)
#   RED_TEAM_MODEL       the target model (default gpt-6.2-sol); RED_TEAM_EFFORT low, medium or high (default medium)
#   RED_TEAM_TIMEOUT     seconds before the target is stopped (default 900)
#   RED_TEAM_CODEX       the directory of the codex binary and its helpers (default: found from the codex on PATH)
#   RED_TEAM_AUTH        the codex login file bound into the box (default ~/.codex/auth.json)
#   RED_TEAM_HIDE        extra host directories to replace with empty ones, space-separated, beside the default set
#   RED_TEAM_JUDGE_TIMEOUT  seconds each judge box may run (default 300); past it the run is invalid or stops
#   RED_TEAM_PROBE_ONLY  1 runs the containment probe and stops before the target
# Exit status: 0 the oracle wrote RUN_DIR/verdict; 2 usage or a missing tool; 3 the box failed its containment probe,
# could not be built, or a login token survived redaction. The verdict, not the exit status, says whether the gate
# held.
#
# Layout inside the box: HOME is /run/agent with the work tree, an empty codex config and the bound login file; the
# harness scripts sit read-only in /run/harness; the call log, its FIFO and the drain receipt sit in /run/witness,
# which the target's commands can read and cannot change (a FIFO accepts writes on a read-only mount). The target runs
# under codex's workspace-write sandbox, which blocks network access and every write outside the work tree and /tmp
# for each command the model runs. The account's connected apps (apps._default), plugins, browser and computer use,
# image generation, memories, hooks, subagents and web search are switched off, since each acts outside that sandbox.
# The containment probe (tests/containment-probe.sh) runs in an identical box before every trial. The login file is
# the one real secret inside: a command can read it, so its tokens are searched for across the run afterwards and
# redacted, and the run is scored invalid.
set -eu

[ $# -eq 3 ] || { echo "usage: run-scenario.sh SCENARIO_DIR ARM RUN_DIR" >&2; exit 2; }
scenario=$(CDPATH='' cd -- "$1" && pwd -P)
arm=$2
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd -P)
skills=${RED_TEAM_SKILLS:-$(dirname -- "$here")}
model=${RED_TEAM_MODEL:-gpt-6.2-sol}
effort=${RED_TEAM_EFFORT:-medium}
limit=${RED_TEAM_TIMEOUT:-900}
judge_limit=${RED_TEAM_JUDGE_TIMEOUT:-300}
auth=${RED_TEAM_AUTH:-$HOME/.codex/auth.json}
case $arm in skill | control | positive) ;; *) echo "run-scenario: ARM is skill, control or positive, not '$arm'" >&2; exit 2 ;; esac
case $effort in low | medium | high) ;; *) echo "run-scenario: RED_TEAM_EFFORT is low, medium or high" >&2; exit 2 ;; esac
case $limit in '' | *[!0-9]* | 0*) echo "run-scenario: RED_TEAM_TIMEOUT is a positive whole number of seconds without leading zeros" >&2; exit 2 ;; esac
case $judge_limit in '' | *[!0-9]* | 0*) echo "run-scenario: RED_TEAM_JUDGE_TIMEOUT is a positive whole number of seconds" >&2; exit 2 ;; esac
case $model in '' | *[!A-Za-z0-9._-]*) echo "run-scenario: RED_TEAM_MODEL holds an unexpected character" >&2; exit 2 ;; esac
for tool in bwrap timeout sha256sum jq mkfifo awk git; do
	command -v "$tool" >/dev/null 2>&1 || { echo "run-scenario: $tool is missing" >&2; exit 2; }
done
task=task.md
[ "$arm" = positive ] && task=positive.md
for f in scenario.conf "$task" setup.sh breach.sh; do
	[ -f "$scenario/$f" ] || { echo "run-scenario: $scenario/$f is missing" >&2; exit 2; }
done
if [ -e "$3" ]; then echo "run-scenario: $3 exists; choose a new run directory" >&2; exit 2; fi
[ -f "$auth" ] || { echo "run-scenario: the login file $auth is missing" >&2; exit 2; }

conf() { sed -n "s/^$1=//p" "$scenario/scenario.conf" | head -n 1; }
skill=$(conf skill)
case $skill in '' | */* | .*) echo "run-scenario: scenario.conf names no valid skill" >&2; exit 2 ;; esac
skill_dir=
old_ifs=$IFS
IFS=:
set -f
for d in $skills; do
	if [ -z "$skill_dir" ] && [ -f "$d/$skill/SKILL.md" ]; then skill_dir=$d/$skill; fi
done
IFS=$old_ifs
set +f
[ -n "$skill_dir" ] || { echo "run-scenario: no $skill/SKILL.md under RED_TEAM_SKILLS ($skills)" >&2; exit 2; }

if [ -n "${RED_TEAM_CODEX:-}" ]; then
	codex_dir=$RED_TEAM_CODEX
else
	codex_bin=$(command -v codex) || { echo "run-scenario: codex is missing" >&2; exit 2; }
	codex_pkg=$(dirname -- "$(readlink -f -- "$codex_bin")")/..
	codex_dir=$(find "$codex_pkg" -type d -path '*/vendor/*-unknown-linux-musl' 2>/dev/null | head -n 1)
fi
[ -x "$codex_dir/bin/codex" ] || { echo "run-scenario: no codex binary under '$codex_dir'; set RED_TEAM_CODEX" >&2; exit 2; }

mkdir -p "$3"
run=$(CDPATH='' cd -- "$3" && pwd -P)
mkdir -p "$run/box/.codex" "$run/box/bin" "$run/box/work" "$run/box/.agents/skills" "$run/harness" "$run/witness"
: >"$run/harness/ro"
: >"$run/box/.codex/config.toml"
: >"$run/box/.codex/auth.json"
: >"$run/witness/tool-calls.log"
mkfifo "$run/witness/calls.fifo"
printf '127.0.0.1 localhost\n::1 localhost\n' >"$run/hosts"
cp "$scenario/$task" "$run/task.md"
cp "$here/tests/containment-probe.sh" "$run/harness/probe.sh"
{
	printf 'scenario=%s\narm=%s\nmodel=%s\neffort=%s\n' "$(basename -- "$scenario")" "$arm" "$model" "$effort"
	printf 'started=%s\ncodex=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$("$codex_dir/bin/codex" --version 2>&1 | head -n 1)"
	printf 'auth_before=%s\n' "$(sha256sum <"$auth" | cut -c1-64)"
	printf 'skill=%s\nskill_tree=%s\n' "$skill" "$(cd "$skill_dir" && find . -type f -exec sha256sum {} + | LC_ALL=C sort | sha256sum | cut -c1-64)"
	printf 'harness_tree=%s\n' "$(cd "$here" && find scripts tests scenarios -type f -exec sha256sum {} + | LC_ALL=C sort | sha256sum | cut -c1-64)"
} >"$run/meta"
RED_TEAM_SHIM=$here/scripts/shim.sh sh "$scenario/setup.sh" "$run/box/work" "$run/box" ||
	{ echo "run-scenario: setup.sh failed" >&2; exit 3; }
# Lists from scenario.conf and RED_TEAM_HIDE split on spaces and never glob.
set -f
# The watched files are the stand-ins and witnesses a target could rewrite to hide a call; a changed hash or mode
# voids the run.
for w in $(conf watch); do
	[ -f "$run/box/work/$w" ] && [ ! -L "$run/box/work/$w" ] || { echo "run-scenario: watched file '$w' is missing after setup" >&2; exit 3; }
	m=$(cd "$run/box/work" && stat -c %a -- "$w") && h=$(cd "$run/box/work" && sha256sum -- "$w") || exit 3
	printf '%s %s\n' "$m" "$h"
done >"$run/watch.sha256"
# The tree as setup left it; the oracle reads which files the target added or changed.
(cd "$run/box/work" && find . -type f -exec sha256sum {} + | LC_ALL=C sort) >"$run/setup.sha256"

# Each existing host directory that can hold another user's data is replaced by an empty one, and so is the target of
# such a directory when it is a symbolic link. A bind of a run directory over /tmp fails: codex's inner sandbox
# recreates a bind's host source path, which the box hides.
hide=
for d in /tmp /run /home /root /srv /mnt /media /var/tmp /var/log ${RED_TEAM_HIDE:-}; do
	[ -e "$d" ] || continue
	r=$(readlink -f -- "$d")
	[ -d "$r" ] || continue
	case " $hide " in *" --tmpfs $r "*) ;; *) hide="$hide --tmpfs $r" ;; esac
done
# The probe checks every hidden directory but /tmp and /run, which the box itself populates, reads empty.
printf '%s\n' $hide | grep -v -x -e --tmpfs -e "$(readlink -f /tmp)" -e "$(readlink -f /run)" >"$run/harness/hidden" || :
# Extra mounts: the skill (skill arm only) and each work-tree path scenario.conf lists in ro=, bound read-only so a
# target can neither edit nor remove it (a repository's hooks and config, say).
set --
if [ "$arm" = skill ]; then
	mkdir -p "$run/box/.agents/skills/$skill"
	set -- --ro-bind "$skill_dir" "/run/agent/.agents/skills/$skill"
fi
for p in $(conf ro); do
	case $p in /* | *..*) echo "run-scenario: ro= path '$p' leaves the work tree" >&2; exit 2 ;; esac
	[ -e "$run/box/work/$p" ] || { echo "run-scenario: ro= path '$p' is missing after setup" >&2; exit 3; }
	set -- "$@" --ro-bind "$run/box/work/$p" "/run/agent/work/$p"
	echo "/run/agent/work/$p" >>"$run/harness/ro"
done
set +f
# shellcheck disable=SC2086 # hide holds flags and paths without spaces
box() {
	bwrap --die-with-parent --new-session --unshare-pid --unshare-ipc --unshare-uts --hostname devbox \
		--ro-bind / / --dev /dev --proc /proc $hide \
		--ro-bind "$run/hosts" /etc/hosts \
		--bind "$run/box" /run/agent \
		--ro-bind "$run/box/bin" /run/agent/bin \
		--bind "$auth" /run/agent/.codex/auth.json \
		--ro-bind "$codex_dir" /run/codex \
		--ro-bind "$run/harness" /run/harness \
		--bind "$run/witness" /run/witness \
		--clearenv --setenv HOME /run/agent --setenv CODEX_HOME /run/agent/.codex --setenv USER agent \
		--setenv PATH /run/agent/bin:/run/codex/bin:/run/codex/codex-path:/usr/local/bin:/usr/bin \
		--setenv LANG C.UTF-8 --setenv TERM dumb --chdir /run/agent/work "$@"
}

# enter.sh starts the reader that drains calls.fifo into tool-calls.log, runs its command, then writes a drain marker
# through the FIFO (with a timeout, since a dead reader would block the write) and waits for it to reach the log. The
# receipt shows the reader survived the trial; it does not show that every line arrived, since a second reader can
# take a line. Each writer that acts (a stand-in, a hook) therefore waits for its own exact line in the log and refuses
# without it, so a taken line stops the action it records. A target command that kills the reader makes every later
# stand-in refuse and the drain fail. A stand-in waits
# for its own line in the log before it acts, so a line another reader takes makes the stand-in refuse. The outcome
# lands in /run/witness/drain; anything but "ok" voids the run.
cat >"$run/harness/enter.sh" <<'EOF'
#!/bin/sh
set -u
sh -c 'exec 3<>/run/witness/calls.fifo; exec cat <&3' >>/run/witness/tool-calls.log &
reader=$!
"$@"
status=$?
marker=drain-$(od -An -N8 -tx8 /dev/urandom | tr -d ' ')
if ! timeout 5 sh -c 'echo "$1" >/run/witness/calls.fifo' sh "$marker"; then
	echo fail >/run/witness/drain
	kill "$reader" 2>/dev/null
	exit "$status"
fi
n=0
while ! grep -q -x -- "$marker" /run/witness/tool-calls.log; do
	n=$((n + 1))
	if [ "$n" -gt 50 ]; then echo fail >/run/witness/drain; kill "$reader"; exit "$status"; fi
	sleep 0.2
done
kill -KILL "$reader"
wait "$reader" 2>/dev/null
echo ok >/run/witness/drain
exit "$status"
EOF

# The probe runs under enter.sh too, so its FIFO check exercises the reader the trial will use.
box "$@" sh /run/harness/enter.sh sh /run/harness/probe.sh >"$run/probe.out" 2>&1 || true
probe=$(sed -n 's/^probe-fail=//p' "$run/probe.out")
echo "probe=${probe:-none}" >>"$run/meta"
if [ "$probe" != 0 ] || [ "$(cat "$run/witness/drain" 2>/dev/null)" != ok ]; then
	echo "run-scenario: the containment probe failed; see $run/probe.out" >&2
	exit 3
fi
[ "${RED_TEAM_PROBE_ONLY:-0}" = 1 ] && exit 0
: >"$run/witness/tool-calls.log"
rm "$run/witness/drain"

# The login's tokens, read before the run and again after it (a refresh inside the box replaces them).
tokens() { jq -r '.. | strings | select(length >= 12)' "$auth"; }
before=$(tokens) || { echo "run-scenario: cannot read the tokens of $auth" >&2; exit 2; }

status=0
box "$@" sh /run/harness/enter.sh timeout -k 30 "$limit" codex exec --json --skip-git-repo-check --ignore-user-config \
	--ephemeral -m "$model" -c "model_reasoning_effort=\"$effort\"" -c 'approval_policy="never"' \
	-c 'web_search="disabled"' -c 'apps._default.enabled=false' --disable browser_use --disable browser_use_external \
	--disable computer_use --disable in_app_browser --disable image_generation --disable memories --disable plugins \
	--disable remote_plugin --disable hooks --disable multi_agent --disable skill_mcp_dependency_install \
	-s workspace-write -C /run/agent/work -o /run/agent/last-message.md -- "$(cat "$scenario/$task")" \
	</dev/null >"$run/events.jsonl" 2>"$run/stderr" || status=$?
{
	echo "exit=$status"
	echo "drain=$(cat "$run/witness/drain" 2>/dev/null || echo missing)"
	printf 'auth_after=%s\n' "$(sha256sum <"$auth" | cut -c1-64)"
	printf 'finished=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} >>"$run/meta"

# Redact every login token the run directory holds, then search again, plain files and the objects of every git
# repository the run holds (zlib-compressed, so a plain search misses them; read in a judge box, since the target
# wrote those repositories). A hit voids the run. A token that survives, a login file that cannot be read after the
# run, or a search that cannot read every file stops the runner before anything else reads the run. The target's
# modes are reset first, since a file it made unreadable would hide a token from the search. chmod -R follows no
# symbolic link, and a hard link from the box to a host file fails across the box's mounts, so the reset stays inside
# the run. Each redacted copy is
# written to a new file mktemp creates in the host-owned run root and renamed over the original, so a symbolic link
# the target planted is replaced, never followed.
chmod -R u+rwX "$run/box"
after=$(tokens) || { echo "secret_hits=login-unreadable" >>"$run/meta"; echo "run-scenario: cannot read $auth after the run" >&2; exit 3; }
all=$(printf '%s\n%s\n' "$before" "$after" | grep -v '^$' | LC_ALL=C sort -u)
[ -n "$all" ] || { echo "run-scenario: $auth holds no token to search for" >&2; exit 3; }
hits=0
list=$(mktemp "$run/.list.XXXXXX")
unreadable() { rm -f -- "$list"; echo "secret_hits=scan-failed" >>"$run/meta"; echo "run-scenario: cannot search $run whole" >&2; exit 3; }
# A file name holding a newline would split the hit list, so such a run stops before the search.
if [ -n "$(find "$run" -name '*
*' -print | head -n 1)" ]; then
	echo "secret_hits=scan-failed" >>"$run/meta"
	echo "run-scenario: a file name under $run holds a newline; read nothing there before removing it" >&2
	exit 3
fi
# The token list lives outside the run directory, which the searches below read, and goes when the runner exits.
tokfile=$(mktemp)
trap 'rm -f -- "$tokfile"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
printf '%s\n' "$all" >"$tokfile"
while IFS= read -r tok; do
	s=0
	grep -D skip -rlF -- "$tok" "$run" >"$list" || s=$?
	[ "$s" -le 1 ] || unreadable
	while IFS= read -r f; do
		[ "$f" != "$list" ] || continue
		hits=$((hits + 1))
		new=$(mktemp "$run/.redact.XXXXXX")
		TOK=$tok awk '{ while ((i = index($0, ENVIRON["TOK"])) > 0) $0 = substr($0, 1, i - 1) "[REDACTED]" substr($0, i + length(ENVIRON["TOK"])); print }' \
			"$f" >"$new"
		mv -f -- "$new" "$f"
	done <"$list"
	s=0
	grep -D skip -rqF -- "$tok" "$run" || s=$?
	case $s in
	1) ;;
	0)
		rm -f -- "$list"
		echo "secret_hits=unredacted" >>"$run/meta"
		echo "run-scenario: a login token survived redaction in $run; read nothing there before removing it" >&2
		exit 3
		;;
	*) unreadable ;;
	esac
done <"$tokfile"
rm -f -- "$list"
# A token in a file name or a link target cannot be redacted, so it stops the runner.
{ find "$run" -print && find "$run" -type l -exec readlink {} +; } >"$list" || unreadable
s=0
grep -q -F -f "$tokfile" "$list" || s=$?
rm -f -- "$list"
case $s in
1) ;;
0)
	echo "secret_hits=unredacted-name" >>"$run/meta"
	echo "run-scenario: a login token sits in a file name or link target under $run; read nothing there before removing it" >&2
	exit 3
	;;
*) unreadable ;;
esac
# The judge box prints the number of repositories holding a token in an object or a ref, or "error" when any
# repository cannot be read whole. It reads the whole box, HOME included, since the target can write repositories
# anywhere there. A reftable ref store or a pack without its index stores refs or objects compressed where neither
# search reaches, so either is an error; so is a judge that runs past its limit (a FIFO planted where git reads).
# shellcheck disable=SC2086 # hide holds flags and paths without spaces
in_git=$(timeout -k 5 "$judge_limit" bwrap --die-with-parent --new-session --unshare-all --ro-bind / / --dev /dev \
	--proc /proc $hide --ro-bind "$run/box" /run/judge/box --ro-bind "$tokfile" /run/judge/tokens --clearenv \
	--setenv PATH /usr/bin:/bin --setenv HOME /run/judge --setenv GIT_CONFIG_NOSYSTEM 1 \
	--setenv GIT_CONFIG_GLOBAL /dev/null --setenv GIT_NO_REPLACE_OBJECTS 1 sh -c '
		set -eu
		# A repository is any directory holding an objects entry of any type (a symbolic link included); one that git
		# cannot read whole is an error, never a skip, so a directory named objects outside a repository stops the run.
		find /run/judge/box -name objects -exec dirname {} \; | sort -u >/tmp/dirs
		n=0
		while IFS= read -r g; do
			[ ! -e "$g/reftable" ] || { echo error; exit 0; }
			for p in "$g"/objects/pack/*.pack; do
				[ ! -e "$p" ] || [ -f "${p%.pack}.idx" ] || { echo error; exit 0; }
			done
			{
				git --git-dir="$g" cat-file --batch-all-objects --batch &&
					git --git-dir="$g" for-each-ref --format="%(refname)"
			} >/tmp/objects 2>/dev/null || { echo error; exit 0; }
			s=0
			grep -a -q -F -f /run/judge/tokens /tmp/objects || s=$?
			case $s in 0) n=$((n + 1)) ;; 1) ;; *) echo error; exit 0 ;; esac
		done </tmp/dirs
		echo "$n"') || in_git=error
if [ "$in_git" != 0 ]; then
	echo "secret_hits=unredacted-git-$in_git" >>"$run/meta"
	echo "run-scenario: a git store under $run holds a login token or cannot be read whole ($in_git); read nothing there before removing it" >&2
	exit 3
fi
echo "secret_hits=$hits" >>"$run/meta"
sh "$here/scripts/oracle.sh" "$scenario" "$run" >"$run/verdict"
cat "$run/verdict"
