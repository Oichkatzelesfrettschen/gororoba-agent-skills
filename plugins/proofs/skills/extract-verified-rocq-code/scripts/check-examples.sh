#!/bin/sh
# Usage: sh scripts/check-examples.sh
# Replays the measured rows of this skill on whichever of the three opam
# switches this host holds, named by ROCQ_SWITCH (default rocq-9.3, built-in
# Extraction), CERTIROCQ_SWITCH (default rocq-certirocq, CertiRocq to C) and
# VERIFIED_EXT_SWITCH (default rocq-verified-ext, verified extraction to Malfunction).
# Compiles in a temporary directory it removes; writes nothing else.
# Exit status: 0 every row was run and holds, 1 a row moved (the line names
# it), 3 not run: opam is missing or a switch is absent (each absent switch
# prints "not run" with its name). A moved row outranks an absent switch.
set -eu

rocq_switch=${ROCQ_SWITCH:-rocq-9.3}
certirocq_switch=${CERTIROCQ_SWITCH:-rocq-certirocq}
verified_switch=${VERIFIED_EXT_SWITCH:-rocq-verified-ext}

command -v opam >/dev/null || {
  echo "check-examples: not run: opam is not on PATH" >&2
  exit 3
}
here=$(cd "$(dirname "$0")/.." && pwd)
work=
trap 'status=$?; [ -z "$work" ] || rm -r "$work" </dev/null || :; exit "$status"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
work=$(mktemp -d)
cp -R "$here/examples/." "$work/"
status=0
skipped=0
fail() {
  echo "check-examples: MOVED: $1" >&2
  status=1
}
want() { # want FILE TEXT LABEL
  grep -q -F -- "$2" "$1" || fail "$3: expected '$2'"
}
have_switch() {
  opam switch list --short 2>/dev/null | grep -q -x -F "$1"
}
version_is() { # version_is SWITCH VERSION: the switch's rocq reports exactly that version
  v=$(opam exec --switch="$1" -- rocq --print-version 2>/dev/null) || {
    fail "rocq --print-version failed in switch $1"
    return 1
  }
  case $v in
    "$2"\ *|"$2") echo "switch $1: Rocq $2" ;;
    *) fail "switch $1 reports Rocq $v, expected $2"; return 1 ;;
  esac
}
in_switch() { # in_switch SWITCH DIR COMMAND...
  sw=$1
  dir=$2
  shift 2
  (cd "$dir" && opam exec --switch="$sw" -- "$@")
}

if have_switch "$rocq_switch"; then
  version_is "$rocq_switch" 9.3.0 || :
  in_switch "$rocq_switch" "$work/builtin" rocq compile -q -w +default extraction.v >"$work/builtin/extraction.log" 2>&1 ||
    fail "builtin/extraction.v no longer compiles under -w +default"
  want "$work/builtin/extraction.log" 'let rec sum_to' 'built-in extraction prints the function'
  want "$work/builtin/extraction.log" 'Closed under the global context' 'Print Assumptions on the extraction root'
  in_switch "$rocq_switch" "$work/builtin" rocq compile -q extract_override.v >"$work/builtin/override.log" 2>&1 ||
    fail "builtin/extract_override.v no longer compiles"
  want "$work/builtin/override.log" 'Closed under the global context' 'Print Assumptions before Extract Constant'
  want "$work/builtin/override.log" 'let two = 666' 'Extract Constant replaces the code unseen'
  in_switch "$rocq_switch" "$work/builtin" rocq compile -q axiom_realize.v >"$work/builtin/axiom.log" 2>&1 ||
    fail "builtin/axiom_realize.v no longer compiles without warning options"
  want "$work/builtin/axiom.log" 'AXIOM TO BE REALIZED' 'informative axiom extracts to a failwith stub'
  if in_switch "$rocq_switch" "$work/builtin" rocq compile -q -w +extraction-axiom-to-realize axiom_realize.v >"$work/builtin/axiom-fatal.log" 2>&1; then
    fail "-w +extraction-axiom-to-realize no longer rejects an informative axiom"
  fi
else
  echo "check-examples: not run: switch $rocq_switch is absent" >&2
  skipped=1
fi

if have_switch "$certirocq_switch"; then
  version_is "$certirocq_switch" 9.1.1 || :
  in_switch "$certirocq_switch" "$work/certirocq" rocq compile -q Tiny.v >"$work/certirocq/tiny.log" 2>&1 ||
    fail "certirocq/Tiny.v no longer compiles"
  [ -s "$work/certirocq/Tiny.double.c" ] || fail "CertiRocq Compile wrote no Tiny.double.c"
  [ -s "$work/certirocq/Tiny.double.h" ] || fail "CertiRocq Compile wrote no Tiny.double.h"
  closed=$(grep -c -F 'Closed under the global context' "$work/certirocq/tiny.log" || true)
  [ "$closed" -eq 2 ] || fail "certirocq/Tiny.v: two closed reports expected (specification and root), found $closed"
else
  echo "check-examples: not run: switch $certirocq_switch is absent" >&2
  skipped=1
fi

if have_switch "$verified_switch"; then
  version_is "$verified_switch" 9.1.1 || :
  in_switch "$verified_switch" "$work/verified" rocq compile -q Tiny.v >"$work/verified/tiny.log" 2>&1 ||
    fail "verified/Tiny.v no longer compiles"
  want "$work/verified/tiny.log" '$def_Tiny_double' 'Verified Extraction prints a Malfunction module'
  want "$work/verified/tiny.log" 'Closed under the global context' 'Print Assumptions on the specification theorem'
  if grep -q -F 'extraction is not verified' "$work/verified/tiny.log"; then
    fail "verified/Tiny.v: the plugin reports constructors outside its verified fragment"
  fi
else
  echo "check-examples: not run: switch $verified_switch is absent" >&2
  skipped=1
fi

[ "$status" -eq 0 ] || exit 1
[ "$skipped" -eq 0 ] || {
  echo "check-examples: the rows that ran hold; the switches above were not run" >&2
  exit 3
}
echo "check-examples: every row was run and holds"
