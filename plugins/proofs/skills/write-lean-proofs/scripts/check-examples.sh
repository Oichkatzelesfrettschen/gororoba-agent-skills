#!/bin/sh
# Usage: sh scripts/check-examples.sh [PACKAGES_DIR]
# Replays the measured rows of this skill's references on the installed Lean:
# examples/good elaborates with no warning; examples/bad holds the
# calibration inputs, each with the axiom report the references state;
# examples/replay builds with warnings as errors, and leanchecker accepts its
# true module and rejects the one that holds a declaration of type False.
# PACKAGES_DIR is a Lake packages directory that holds a built Mathlib
# (for gororoba-math, lean/.lake/packages); with it, examples/mathlib is
# elaborated too, at about 3.5 GB of memory. Without it that part reports
# "not run". Works in a temporary directory it removes; writes nothing else.
# Exit status: 0 every row was run and holds, 1 a row moved (the line names
# it), 3 not run: lean is missing, or a part was skipped (each skipped part
# prints "not run" with its reason: no lake, no working bwrap sandbox, no
# PACKAGES_DIR). A moved row outranks a skipped part.
set -eu

command -v lean >/dev/null || {
  echo "check-examples: not run: lean is not on PATH" >&2
  exit 3
}
here=$(cd "$(dirname "$0")/.." && pwd)
packages=${1:-}
# The checks below run from a scratch directory, so a relative PACKAGES_DIR is resolved here.
if [ -n "$packages" ]; then
  packages=$(CDPATH='' cd -- "$packages" && pwd) || {
    echo "check-examples: $1 is not a directory" >&2
    exit 1
  }
fi
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
cp -R "$here/examples/." "$work/"
cd "$work"
status=0
skipped=0
skip() {
  echo "check-examples: not run: $1" >&2
  skipped=1
}
fail() {
  echo "check-examples: MOVED: $1" >&2
  status=1
}
want() { # want FILE TEXT LABEL: the log holds the text
  grep -q -F -- "$2" "$1" || fail "$3: expected '$2'"
}

lean --version

for source in good/*.lean; do
  lean "$source" >"$source.log" 2>&1 || fail "$source no longer elaborates"
  [ -s "$source.log" ] && fail "$source prints a message: $(head -n 1 "$source.log")"
done

lean bad/Sorry.lean >bad/Sorry.log 2>&1 || fail "bad/Sorry.lean: exit status changed (a sorry was a warning)"
want bad/Sorry.log 'declaration uses `sorry`' 'sorry warning'
want bad/Sorry.log "'unproved' depends on axioms: [sorryAx]" 'sorry axiom report'

lean bad/NativeFalse.lean >bad/NativeFalse.log 2>&1 || fail "bad/NativeFalse.lean no longer elaborates (the implemented_by row of trust.md changed)"
want bad/NativeFalse.log "'boom' depends on axioms: [g_native._native.native_decide.ax_" 'native_decide axiom name'

lean bad/SkipKernel.lean >bad/SkipKernel.log 2>&1 || fail "bad/SkipKernel.lean no longer elaborates"
want bad/SkipKernel.log "'unchecked' does not depend on any axioms" 'skipKernelTC is invisible to #print axioms'

lean bad/BvNative.lean >bad/BvNative.log 2>&1 || fail "bad/BvNative.lean no longer elaborates"
want bad/BvNative.log '_native.bv_decide.ax_' 'bv_decide axiom name'

if command -v lake >/dev/null; then
  cd replay
  lake build --wfail >build.log 2>&1 || fail "replay: lake build --wfail rejects the project (the skipKernelTC row of trust.md changed)"
  lake env leanchecker Replay.Good >good.log 2>&1 || fail "replay: leanchecker rejects a true theorem"
  if lake env leanchecker Replay.Bogus >bogus.log 2>&1; then
    fail "replay: leanchecker accepted a declaration of type False"
  fi
  want bogus.log "while replaying declaration 'bogus'" 'kernel replay rejection'
  lake env leanchecker Replay.Uses >uses.log 2>&1 || fail "replay: leanchecker on the importing module alone now rejects it (the bare-module row of trust.md changed)"
  if lake env leanchecker Replay.Uses Replay.Bogus >all.log 2>&1; then
    fail "replay: leanchecker over every module accepted the false theorem"
  fi
  if lake env leanchecker -v Replay >prefix.log 2>&1; then
    fail "replay: leanchecker on the prefix Replay accepted the false theorem (the prefix row of trust.md changed)"
  fi
  want prefix.log 'replaying Replay.Good' 'prefix replay of every module'
  cd ..
else
  skip "replay rows (lake is not on PATH)"
fi

# lake comparator builds inside a bwrap sandbox with its own network
# namespace; a host that forbids that cannot run the rows at all.
if command -v lake >/dev/null && command -v bwrap >/dev/null &&
  bwrap --unshare-net --ro-bind / / true >/dev/null 2>&1; then
  cd comparator
  lake build >build.log 2>&1 || fail "comparator: the example project no longer builds"
  lake comparator >good.log 2>&1 </dev/null || fail "comparator: the matching solution is rejected: $(tail -n 1 good.log)"
  if lake comparator --config comparator-wrong.json >wrong.log 2>&1 </dev/null; then
    fail "comparator: a solution with a different statement is accepted"
  fi
  want wrong.log 'theorem statement do not match' 'comparator statement mismatch'
  cd ..
else
  skip "comparator rows (lake comparator needs lake and a bwrap sandbox that may create a network namespace)"
fi

if [ -n "$packages" ]; then
  [ -d "$packages/mathlib/.lake/build/lib/lean" ] || {
    echo "check-examples: $packages holds no built mathlib" >&2
    exit 1
  }
  path=
  for lib in "$packages"/*/.lake/build/lib/lean; do
    path="$path$lib:"
  done
  LEAN_PATH=$path lean mathlib/Structures.lean >mathlib/Structures.log 2>&1 || fail "mathlib/Structures.lean no longer elaborates: $(grep -m 1 error mathlib/Structures.log)"
  want mathlib/Structures.log 'WittVector : ' 'Mathlib structures'
else
  skip "mathlib/Structures.lean (no PACKAGES_DIR argument)"
fi

[ "$status" -eq 0 ] || exit 1
[ "$skipped" -eq 0 ] || {
  echo "check-examples: the rows that ran hold; the parts above were not run" >&2
  exit 3
}
echo "check-examples: every row was run and holds"
