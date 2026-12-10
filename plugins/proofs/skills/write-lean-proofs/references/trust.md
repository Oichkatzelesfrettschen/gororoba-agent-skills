# What a Lean verdict rests on

Measured on Lean 4.35.0 on 2026-11-15 unless a row cites the manual
(https://lean-lang.org/doc/reference/latest, "Validating a Lean Proof" and
"Axioms") or the release notes. The example files are under `../examples`
and `../scripts/check-examples.sh` replays every row marked "example".

## The escalating checks (manual, "Validating a Lean Proof")

| Check | Guards against | Leaves open |
|---|---|---|
| `lake build +Module` with no error and no warning | unfinished goals, tactic errors, `sorry` in that theorem | `sorry` and axioms in dependencies |
| `#print axioms thm` shows only `propext`, `Classical.choice`, `Quot.sound` | `sorry` anywhere below (`sorryAx`), native evaluation (`_native` in a name), declared axioms | declarations that never went through the kernel; a misleading statement |
| kernel replay of the `.olean` files: `leanchecker`, `lake check` | bugs in the handling of the kernel's state; metaprograms that add unchecked declarations | crafted `.olean` files (the replay trusts their structure); a misleading statement |
| `lake check --paranoid`, `lake comparator` | a bug in one kernel; a solution that proves a different statement | what the statement means |

The manual separates an honest author, who can still make mistakes, from a
malicious one, and counts unreviewed machine-generated proofs with the
second. For those it prescribes the replay and comparator rows.

## Axiom reports (measured)

| Proof | `#print axioms` |
|---|---|
| `by decide` on `2 + 2 = 4` | does not depend on any axioms |
| `by decide +kernel` on `10 ^ 20 % 7 = 2` | does not depend on any axioms |
| `by omega` | `propext`, `Quot.sound` |
| `by simp` on a list identity | `propext` |
| `by grind`, `by lia` | `propext`, `Classical.choice`, `Quot.sound` |
| `by bv_decide` on a goal its preprocessing closes (`x &&& x = x`) | `propext`, `Classical.choice`, `Quot.sound` |
| `by bv_decide` in theorem `bvd` on a goal that reaches the SAT solver | the three, and `bvd._native.bv_decide.ax_1_5` |
| a tactic that fails (`bv_decide` timing out) | `sorryAx` beside the others: the error is the verdict, the declaration still exists |
| Mathlib `ring`, `lia` over ℝ and ℤ | `propext`, `Classical.choice`, `Quot.sound` |
| `sorry` | `sorryAx` |
| `by native_decide` in theorem `t2` | `t2._native.native_decide.ax_1_1` |
| `Classical.em p` | `propext`, `Classical.choice`, `Quot.sound` |

Three consequences. A constructive or choice-free claim cannot use
`grind`, `lia` or `bv_decide` as they stand. `bv_decide` checks its SAT
certificate by native evaluation and records that as an axiom, so it sits
with `native_decide` in the trust table. And these axioms are named after
the theorem, so a filter on one fixed axiom name misses them: match
`_native` anywhere in the name, as the manual says.
`Lean.ofReduceBool` and `Lean.trustCompiler` no longer exist; 4.35
removed them (notes, 4.35 breaking changes).

## Trust table

| Mechanism | What it does | `#print axioms` | Kernel replay | Evidence |
|---|---|---|---|---|
| `sorry`, an elaboration error recovered as `sorry` | assumes the goal | `sorryAx` | accepted; the axiom check rejects | example `bad/Sorry.lean` |
| `axiom` | assumes a term | by name | accepted; `lake check` fails on a non-standard axiom | manual |
| `native_decide` | asserts the result of compiled evaluation as an axiom | a `_native` name | accepted; fails the axiom check | example `bad/NativeFalse.lean` |
| `@[implemented_by f]`, `@[extern "c"]`, `@[csimp]` | the compiler runs other code than the kernel sees; `csimp` needs a proof, the first two take none | invisible alone | invisible alone | measured: `theorem g_kernel : g 0 = 0 := rfl` shows no axiom while the compiled `g` returns 1; a theorem then speaks of the kernel body only. With `native_decide` the example derives `False` |
| `set_option debug.skipKernelTC true` | adds the declaration without the kernel | does not depend on any axioms, even for a declaration of type `False` | rejected: `(kernel) declaration type mismatch` | example `replay/`: `lake build --wfail` exit 0, `leanchecker` exit 1 |
| `debug.skipKernelTC = true` under `[leanOptions]` of `lakefile.toml` | the same, for every module, with nothing in any `.lean` file | does not depend on any axioms | rejected | measured: a two-theorem project builds with `--wfail`; `leanchecker` over all its modules exits 1. Read the lakefile's options as part of an audit |
| `unsafe def`, `partial def`, `opaque` | outside the logic, or opaque to it; a theorem cannot unfold them | none | none | manual, "Recursive Definitions" |
| `decide +kernel` | the kernel evaluates the `Decidable` instance; the elaborator skips its own check | none | re-evaluated | measured |
| `bv_decide` | bit-blasts to SAT and checks the certificate by native evaluation | a `_native.bv_decide` name once the solver runs | accepted; fails the axiom check | measured on a `BitVec 16` goal; notes, 4.35 |
| `lean --trust=N` above 0 | imported modules are not re-checked | n/a | the replay re-checks them | help |
| `lake build --old` | skips rebuilding dependents | n/a | stale objects | help |
| a prebuilt `.olean` that differs from its source (a vendored build, a downloaded cache) | Lake compares trace files and not contents, so `lake build --wfail` reports the target up to date and loads the file | observed: the forged declaration reports no axioms while a theorem that uses it still reports `[propext]`, the list of the honest build (hypothesis: the report of an imported theorem is read from data stored with its own module) | rejected by `lake env leanchecker PREFIX` over the dependency's modules and by `lake check`; `leanchecker` over the project's own prefix passes, since imports are assumed | measured 2026-11-18 on a 60-module dependency; on 2026-11-19 a forged value differing from the honest one in one implicit argument gave a default `#print` and axiom report byte-identical to the honest build's, and `set_option pp.explicit true` showed the difference (E39) |
| a metaprogram calling `addDecl` variants | can add declarations by other routes | depends | the replay is the check | manual |

## The False example

```lean
def f (_ : Nat) : Nat := 1
@[implemented_by f] def g (_ : Nat) : Nat := 0
theorem g_kernel : g 0 = 0 := rfl
theorem g_native : g 0 = 1 := by native_decide
theorem boom : False := by
  have h := g_kernel; rw [g_native] at h; exact absurd h (by decide)
```

This elaborates with exit 0 on 4.35.0, and `#print axioms boom` prints
`[g_native._native.native_decide.ax_1_1]`. The kernel sees `g 0 = 0`,
the compiled code computes `1`, and `native_decide` records the compiled
answer as an axiom. No kernel bug is involved: the trusted base grew to
include every `implemented_by` and `extern` reachable from the
proposition.

## The declaration that only replay sees

`examples/replay/Replay/Bogus.lean` defines a command that calls
`addDecl` on a theorem `bogus : False` whose value is `True.intro`, and
runs it under `set_option debug.skipKernelTC true in`. Then
`theorem boom : False := bogus` elaborates, `lake build --wfail` exits
0, and `#print axioms boom` prints `does not depend on any axioms`
(measured). Verdict rules 1 and 2 both pass on a proof of `False`.
`lake env leanchecker Replay.Bogus` exits 1 with

```
uncaught exception: while replaying declaration 'bogus':
(kernel) declaration type mismatch, 'bogus' has type
  True
but it is expected to have type
  False
```

So rule 3 is what makes the other two mean something for code whose
metaprograms are not all read.

Which modules the replay covers decides the verdict (measured on
`examples/replay`, where `Replay/Uses.lean` imports `Replay.Bogus` and
proves `importedBoom : False := bogus`):

| Command | Exit | Reading |
|---|---|---|
| `lake env leanchecker Replay.Uses` | 0 | replays the named module; its imports are assumed, so the false theorem passes |
| `lake env leanchecker Replay.Uses Replay.Bogus` | 1 | every module named is replayed |
| `lake env leanchecker -v Replay` | 1, printing `replaying Replay.Good` among its lines | the argument is a module-name prefix: every module `Replay` or `Replay.*` on the search path is replayed |
| `lake env leanchecker --fresh Replay.Uses` | 1, after 197 s and 347 s in two runs on a shared host | replays the imports too, down to Lean's core (`Bogus` imports `Lean`) |
| `lake env leanchecker --fresh Replay.Good` | 0, after 113 s | the cost of `--fresh` on a module with no import beyond the prelude |
| `lake check` | 1, after 323 s | replays the whole export |

A project gate therefore replays every module of the project that holds
a declaration (imports from a prebuilt dependency such as Mathlib are
then assumed, which is the trust the Mathlib cache already carries), and
a verdict on code received from elsewhere uses `--fresh` or
`lake check`.

Cost with Mathlib loaded, measured on gororoba-math's library under a
cgroup memory limit (Lean 4.35.0, Mathlib v4.35.0, seven `module` files
and a root that imports them):

| Call | Time | Peak | Under a limit |
|---|---|---|---|
| one library module | 9.3 s | 6.9 GB | passes under 14 GB |
| two modules in one call | 26 s | 10.0 GB | |
| the root's name `GororobaMath` | 55 s | 27.5 GB | exit 143 (SIGTERM) under 20 GB, 14 GB and 7 GB |

The last row is the prefix rule, not a cost of the root file.
`checkOlean` in the toolchain's `src/lean/LeanChecker.lean` selects
every module `m` with `target.isPrefixOf m` and starts one
`replayFromImports` task per selected module before it waits on any, so
each task imports its own environment and the peaks add. Measured again
on a 32-thread host without a limit (2026-11-16): `leanchecker -v
GororobaMath` prints all eight module names and peaks at 30.5 to
32.1 GB in 50 to 67 s; a byte-identical copy of the root file under the
name `P8`, which is no prefix of another module, replays in 9 s at
6.4 GB, as does an empty importer of any one library module; each of the
seven library modules alone peaks at 6.4 GB, and two in one call at
8.9 GB.

So one call on a library's root name covers every module of the library
when the host has the memory, and a gate on a small host replays one
module per call, where a name that is a prefix of other modules brings
them along. The first two hosted runs of gororoba-math's gate ended with
exit 143 on a 16 GB runner because they named the root.

`leanchecker` skips unsafe and partial declarations. Measured: a
`partial` definition of type `False`, added under
`debug.skipKernelTC`, builds and its module replays with exit 0; a
theorem that uses it is rejected by the kernel (`safe declaration must
not contain partial declaration`), and if that theorem is also forced in
under the option, replay of its module rejects it with the same message.
The skip therefore leaves no theorem unchecked.

## Replay commands

- `lake env leanchecker Module.Name ...` replays the modules named, with
  every module that has one of the names as a prefix, and assumes their
  imports (table above). The manual's instruction
  ("Validating a Lean Proof") runs it with `--fresh`, which replays the
  imports as well.
  `leanchecker` is the toolchain's name for what the manual calls
  `lean4checker`.
- `lake check` builds the default targets, exports them with
  `leanexport`, and replays the export in a `bwrap` sandbox with the
  kernel in its own process; `--paranoid` adds `leanchecker-paranoid`,
  `lean4lean`, `nanoda`, `con-leche` and `con-ron`; `--from-export FILE`
  checks an export made elsewhere. Exit 0 accepted, 1 rejected or a
  non-permitted axiom, 2 could not start (help). Linux only (notes, 4.35).
- `lake comparator` ([comparator.md](comparator.md) has the layout and
  the measured accept and reject) reads `comparator.json`:
  `{"challenge_module": "Challenge", "solution_module": "Solution",
  "theorem_names": ["name"], "permitted_axioms": ["propext",
  "Quot.sound", "Classical.choice"]}`, and checks that each named theorem
  of the solution has the challenge's statement.
- Measured on `examples/bad/NativeFalse.lean` as a project: `lake check`
  exits 1 with `Axiom 'g_native._native.native_decide.ax_1_1' is not
  permitted; it is used by 'g_native'`, after `Lean default kernel
  accepts the solution`. The kernel accepts it because the axiom is a
  legitimate declaration; the axiom check is what rejects.
- Measured on `examples/replay`: `lake check` exits 1 with `Lean
  default kernel rejected the solution` (323 s), so it closes the same
  hole as `leanchecker`.
- Cost: the export includes every dependency, so a Mathlib project replays
  Mathlib. A dependency-free one-theorem project took 287.5 s and the
  `native_decide` project 351 s ([performance.md](performance.md)).

## Kernel fixes that set a floor on the version (notes)

4.33 and 4.34 fixed kernel soundness bugs, three of which gave a proof of
`False` from a deliberately constructed input (definitional-equality
caching, `is_prop` on a stuck type, and reference counting in the
runtime), and 4.33 fixed a soundness bug in the module system (a
`partial` definition lost its marking across a module boundary). They
need crafted input, so they bear on proofs received from elsewhere. A
verdict on such a proof names a toolchain at or above 4.34 and uses an
independent checker.

## Statement fidelity

- `#check @thm` and `set_option pp.explicit true in #check thm` show
  what the binders and coercions are.
- `variable` declarations and `open ... in` change a statement from far
  away; `autoImplicit` true turns a typo into a new universally
  quantified variable, so keep it false.
- `ℕ` subtraction and division truncate; `Finset.sum` over an empty set
  is 0; division by zero is 0 in Mathlib.
- Evaluate an instance: `#eval`, `#reduce`, or `example : stmt_at_3 :=
  by decide`.
- Hypotheses that contradict each other prove anything: try
  `example : hyps → False` with `exact?`, `omega` or `grind`.
- `#guard_msgs in #print axioms thm` with the expected message in a
  docstring pins the axiom list in the source, so a later change fails the
  build (measured).
