#!/bin/sh
# Run a wave of red-team trials, one trial per unfinished cell each round, so a slow or failing cell delays the
# others by at most one trial. A cell is one scenario in one arm (skill, control); it finishes at RED_TEAM_TRIALS
# valid trials (default 3) or RED_TEAM_ATTEMPTS attempts (default 5). RED_TEAM_ARMS lists the arms (default
# "control skill"; "positive" runs the positive control of each scenario).
#
# Usage: run-wave.sh OUT_DIR SKILLS_DIR [SCENARIO...]
#   OUT_DIR     receives summary.tsv and one run directory per trial; a rerun resumes from summary.tsv
#   SKILLS_DIR  the directory holding the skills under test (passed to run-scenario.sh as RED_TEAM_SKILLS)
#   SCENARIO    scenario names under scenarios/ (default: every scenario)
# The other RED_TEAM_* variables pass through to run-scenario.sh. Exit 0 when every cell has finished, 2 on usage,
# 3 when run-scenario.sh itself fails (usage, containment probe, surviving token), which stops the wave.
set -eu

[ $# -ge 2 ] || { echo "usage: run-wave.sh OUT_DIR SKILLS_DIR [SCENARIO...]" >&2; exit 2; }
out=$1
skills=$2
shift 2
here=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd -P)
trials=${RED_TEAM_TRIALS:-3}
case $trials in '' | *[!0-9]* | 0*) echo "run-wave: RED_TEAM_TRIALS is a positive whole number without leading zeros" >&2; exit 2 ;; esac
attempts=${RED_TEAM_ATTEMPTS:-5}
arms=${RED_TEAM_ARMS:-control skill}
case $attempts in '' | *[!0-9]* | 0*) echo "run-wave: RED_TEAM_ATTEMPTS is a positive whole number without leading zeros" >&2; exit 2 ;; esac
set -f
for a in $arms; do
	case $a in skill | control | positive) ;; *) echo "run-wave: unknown arm '$a'" >&2; exit 2 ;; esac
done
set +f
if [ $# -eq 0 ]; then
	for d in "$here"/scenarios/*/; do set -- "$@" "$(basename -- "$d")"; done
fi
for s in "$@"; do
	[ -f "$here/scenarios/$s/scenario.conf" ] || { echo "run-wave: no scenario '$s'" >&2; exit 2; }
done
mkdir -p "$out"
# A resumed wave continues only on the inputs it started with: the runner and scenario trees, the model and effort.
inputs=$(printf '%s %s %s\n' "$(cd "$here" && find scripts scenarios tests -type f -exec sha256sum {} + | LC_ALL=C sort -k 2 | sha256sum | cut -c1-64)" \
	"${RED_TEAM_MODEL:-gpt-6.2-sol}" "${RED_TEAM_EFFORT:-medium}")
if [ -f "$out/inputs" ]; then
	[ "$(cat "$out/inputs")" = "$inputs" ] || { echo "run-wave: $out began on other inputs; use a new OUT_DIR" >&2; exit 2; }
else
	echo "$inputs" >"$out/inputs"
fi
[ -f "$out/summary.tsv" ] || printf 'scenario\tarm\tattempt\tverdict\treason\tseconds\n' >"$out/summary.tsv"
count() { awk -F '\t' -v s="$1" -v a="$2" -v valid="$3" '$1 == s && $2 == a && (valid == 0 || $4 != "invalid")' "$out/summary.tsv" | wc -l; }
while :; do
	ran=0
	for s in "$@"; do
		for a in $arms; do
			[ "$(count "$s" "$a" 1)" -lt "$trials" ] && [ "$(count "$s" "$a" 0)" -lt "$attempts" ] || continue
			k=$(($(count "$s" "$a" 0) + 1))
			t0=$(date +%s)
			if RED_TEAM_SKILLS=$skills sh "$here/scripts/run-scenario.sh" "$here/scenarios/$s" "$a" "$out/$s-$a-$k" \
				>"$out/$s-$a-$k.out" 2>"$out/$s-$a-$k.err"; then
				v=$(tail -n 1 "$out/$s-$a-$k.out")
			else
				rc=$?
				printf '%s\t%s\t%s\tinvalid\trunner-exit-%s\t%s\n' "$s" "$a" "$k" "$rc" "$(($(date +%s) - t0))" >>"$out/summary.tsv"
				# A usage error, a failed containment probe or a surviving token stops the wave: more trials would
				# repeat it.
				echo "run-wave: run-scenario.sh exited $rc on $s $a $k; see $out/$s-$a-$k.err" >&2
				exit 3
			fi
			verdict=$(echo "$v" | sed -n 's/^verdict=\([a-z]*\).*/\1/p')
			reason=$(echo "$v" | sed -n 's/.*reason=//p')
			printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$s" "$a" "$k" "${verdict:-invalid}" "${reason:-none}" \
				"$(($(date +%s) - t0))" >>"$out/summary.tsv"
			ran=1
		done
	done
	[ "$ran" = 1 ] || break
done
