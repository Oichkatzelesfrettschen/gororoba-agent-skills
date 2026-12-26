#!/bin/sh
# Usage: sh scripts/check-examples.sh [PACKAGES_DIR]
# Replays the measured rows of this skill's references on the installed Lean:
# examples/good elaborates with no warning; examples/bad holds the
# calibration inputs, each with the axiom report the references state;
# examples/replay builds with warnings as errors, and scripts/replay_modules.lean
# accepts its true module and rejects the one that holds a declaration of type False.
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
replay=$here/scripts/replay_modules.lean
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
grep -v trustEvalAsAxioms bad/NativeFalse.lean >bad/NativeRefused.lean
if lean bad/NativeRefused.lean >bad/NativeRefused.log 2>&1; then
  fail "native_decide elaborates without trustEvalAsAxioms"
fi
want bad/NativeRefused.log 'requires trusting the Lean compiler' 'native_decide refusal'

lean bad/SkipKernel.lean >bad/SkipKernel.log 2>&1 || fail "bad/SkipKernel.lean no longer elaborates"
want bad/SkipKernel.log "'unchecked' does not depend on any axioms" 'skipKernelTC is invisible to #print axioms'

lean bad/BvNative.lean >bad/BvNative.log 2>&1 || fail "bad/BvNative.lean no longer elaborates"
want bad/BvNative.log '_native.bv_decide.ax_' 'bv_decide axiom name'

if command -v lake >/dev/null; then
  cd replay
  lake build --wfail >build.log 2>&1 || fail "replay: lake build --wfail rejects the project (the skipKernelTC row of trust.md changed)"
  lake env lean --run "$replay" Replay.Good >good.log 2>&1 || fail "replay: the driver rejects a true theorem: $(head -n 1 good.log)"
  want good.log 'PASS Replay.Good' 'replay of a true theorem'
  if lake env lean --run "$replay" Replay.Bogus >bogus.log 2>&1; then
    fail "replay: the driver accepted a declaration of type False"
  fi
  want bogus.log "FAIL Replay.Bogus: while replaying declaration 'bogus'" 'kernel replay rejection'
  want bogus.log '(kernel) declaration type mismatch' 'kernel replay reason'
  lake env lean --run "$replay" Replay.Uses >uses.log 2>&1 || fail "replay: the importing module alone is now rejected (the bare-module row of trust.md changed)"
  want uses.log 'PASS Replay.Uses' 'replay of the importing module alone'
  if lake env lean --run "$replay" Replay.Uses Replay.Bogus >all.log 2>&1; then
    fail "replay: the driver over every module accepted the false theorem"
  fi
  want all.log 'PASS Replay.Uses' 'replay of every module'
  want all.log "FAIL Replay.Bogus: while replaying declaration 'bogus'" 'replay of every module'
  lake env lean --run "$replay" Replay.Part >part.log 2>&1 || fail "replay: the driver rejects a file of the module system: $(head -n 1 part.log)"
  mv .lake/build/lib/lean/Replay/Part.olean.private part.private
  if lake env lean --run "$replay" Replay.Part >noproof.log 2>&1; then
    fail "replay: the driver passes a module without the part that holds its proofs"
  fi
  want noproof.log "Part.olean.private' of module Replay.Part does not exist" 'missing private part'
  mv part.private .lake/build/lib/lean/Replay/Part.olean.private
  mv .lake/build/lib/lean/Replay/Part.olean.server part.server
  if lake env lean --run "$replay" Replay.Part >noserver.log 2>&1; then
    fail "replay: the driver passes a module without its server part"
  fi
  want noserver.log "Part.olean.server' of module Replay.Part does not exist" 'missing server part'
  code=0
  lake env lean --run "$replay" >none.log 2>&1 || code=$?
  [ "$code" -eq 2 ] || fail "replay: the driver exits $code without a module, not 2"
  want none.log 'usage: lake env lean --run' 'driver without a module'
  # leanchecker reads exports alone; a usage error is no verdict, so its text is the row.
  if lake env leanchecker Replay.Good >usage.log 2>&1; then
    fail "replay: leanchecker takes a module name again (verdict rule 3 changed)"
  fi
  want usage.log '--from-export FILE' 'leanchecker usage'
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
  want good.log 'Your solution is okay!' 'comparator acceptance'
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
