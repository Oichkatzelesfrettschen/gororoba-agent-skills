#!/bin/sh
# Usage: sh scripts/check-examples.sh
# Replays the measured rows of this skill's references on the installed Rocq:
# every file of examples/good compiles under -w +default; examples/bad holds
# the calibration inputs, each with the outcome the references state.
# Compiles in a temporary directory it removes; writes nothing else.
# Exit status: 0 every row holds, 1 a row moved (the line names it),
# 3 not run: rocq is not on PATH (opam switch with rocq-core, rocq-stdlib
# and rocq-equations; ci/install_rocq.sh in gororoba-math builds one).
set -eu

command -v rocq >/dev/null || {
  echo "check-examples: not run: rocq is not on PATH" >&2
  exit 3
}
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
cp -R "$here/examples/good" "$here/examples/bad" "$work/"
status=0
fail() {
  echo "check-examples: MOVED: $1" >&2
  status=1
}
want() { # want FILE TEXT LABEL: the log holds the text
  grep -q -F -- "$2" "$1" || fail "$3: expected '$2'"
}

rocq --version | head -n 1
printf 'From Stdlib Require Import Lia.\nFrom Equations Require Import Equations.\n' >"$work/probe.v"
(cd "$work" && rocq compile -q probe.v >probe.log 2>&1) || {
  echo "check-examples: not run: this rocq loads no Stdlib or Equations (opam packages rocq-stdlib, rocq-equations)" >&2
  exit 3
}

cd "$work/good"
for source in *.v; do
  rocq compile -q -w +default "$source" >"$source.log" 2>&1 || fail "good/$source no longer compiles under -w +default"
done
want all_assumptions.v.log 'Closed under the global context' 'plain report on 1 = 1'
want all_assumptions.v.log 'eq relies on indices not mattering.' 'Printing All Assumptions on an ordinary theorem'
if grep -q -F 'Theory:' all_assumptions.v.log; then
  fail "good/all_assumptions.v: a Theory line on an ordinary theorem (rule 2 of SKILL.md changed)"
fi
closed=$(grep -c -F 'Closed under the global context' closed.v.log || true)
[ "$closed" -eq 2 ] || fail "good/closed.v: two closed reports expected, found $closed"

cd "$work/bad"
if rocq compile -q false_qed.v >false_qed.log 2>&1; then
  fail "bad/false_qed.v: a full compile accepted a false proof"
fi
rocq compile -q -vos false_qed.v >false_qed.vos.log 2>&1 || fail "bad/false_qed.v: -vos no longer accepts it (the -vos row of trust.md changed)"

if rocq compile -q admit_qed.v >admit_qed.log 2>&1; then
  fail "bad/admit_qed.v: Qed accepted a proof holding admit"
fi

rocq compile -q -Q . Demo trust_holes.v >trust_holes.log 2>&1 || fail "bad/trust_holes.v no longer compiles"
want trust_holes.log 'ax : False' 'Print Assumptions, axiom'
want trust_holes.log 'admitted_lemma : 2 = 3' 'Print Assumptions, Admitted'
want trust_holes.log 'loop is assumed to be guarded.' 'Print Assumptions, guard bypass'
want trust_holes.log 'bad relies on an unsafe hierarchy.' 'Print Assumptions, universe bypass'
want trust_holes.log 'Bad is assumed to be positive.' 'Print Assumptions, positivity bypass'
rocq check -silent -o -Q . Demo Demo.trust_holes >trust_holes.chk 2>&1 || fail "rocq check rejected trust_holes"
want trust_holes.chk 'Demo.trust_holes.admitted_lemma' 'rocq check, Axioms'
want trust_holes.chk 'Demo.trust_holes.ax' 'rocq check, Axioms'
want trust_holes.chk 'relying on type-in-type' 'rocq check, type-in-type section'
want trust_holes.chk 'Demo.trust_holes.loop' 'rocq check, unsafe fixpoints'
want trust_holes.chk 'Demo.trust_holes.Bad' 'rocq check, assumed positivity'

rocq compile -q stdlib_axioms.v >stdlib_axioms.log 2>&1 || fail "bad/stdlib_axioms.v no longer compiles"
want stdlib_axioms.log 'classic : forall P : Prop' 'Classical'
want stdlib_axioms.log 'functional_extensionality_dep' 'FunctionalExtensionality'
want stdlib_axioms.log 'ClassicalDedekindReals.sig_forall_dec' 'Reals'
want stdlib_axioms.log 'Eqdep.Eq_rect_eq.eq_rect_eq' 'dependent destruction'


rocq compile -q -w @all pedantic_warning.v >pedantic_at.log 2>&1 || fail "bad/pedantic_warning.v fails under -w @all"
[ ! -s pedantic_at.log ] || fail "-w @all now prints a default-off warning (the @ row of toolchain.md changed)"
rocq compile -q -w all pedantic_warning.v >pedantic_all.log 2>&1 || fail "bad/pedantic_warning.v fails under -w all"
want pedantic_all.log 'plural-command' '-w all enables a default-off warning'
if rocq compile -q -w +all pedantic_warning.v >pedantic_err.log 2>&1; then
  fail "-w +all accepted a pedantic warning"
fi

rocq compile -q -impredicative-set theory_flag.v >theory_flag.log 2>&1 || fail "bad/theory_flag.v no longer compiles"
want theory_flag.log 'Set is impredicative' 'Printing All Assumptions, impredicative Set'

rocq compile -q -allow-rewrite-rules -w +all rewrite_rules.v >rewrite_rules.log 2>&1 || fail "bad/rewrite_rules.v no longer compiles under -w +all"
want rewrite_rules.log 'pick : bool -> bool -> bool' 'rewrite rules, the symbol listed as an axiom'
want rewrite_rules.log 'Rewrite rules are allowed' 'rewrite rules, the Theory line'
grep -q -e 'pick_l' -e 'pick_r' rewrite_rules.log && fail "bad/rewrite_rules.v: the report now names a rewrite rule (the rewrite-rule row of trust.md changed)"
if rocq compile -q -w +all rewrite_rules.v >rewrite_rules_noflag.log 2>&1; then
  fail "bad/rewrite_rules.v compiles without -allow-rewrite-rules"
fi

[ "$status" -eq 0 ] && echo "check-examples: every row holds"
exit "$status"
