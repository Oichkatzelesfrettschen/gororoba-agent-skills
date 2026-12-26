# Lean 4.30 to 4.38: what changed for a proof author

Source: the release notes in the Lean reference manual
(leanprover/reference-manual at f8022802, `Manual/Releases`), with
measurements on 4.35.0 where marked. Releases: v4.34.0 on 2026-09-14,
v4.34.1 on 2026-09-24, v4.35.0 on 2026-10-12, v4.36.0 on 2026-11-16,
v4.37.0 on 2026-12-14, v4.37.1 on 2026-12-17; v4.38.0 stands at rc2 of
2026-12-19. Mathlib tags follow Lean's (`v4.35.0`).

## 4.38 (measured on 4.38.0-rc2; the notes of 4.36 to 4.38 are not read)

- `leanchecker` reads an export alone: `leanchecker MODULE`, `--fresh` and
  `--verbose` are gone (PR 16690). Replay modules with
  `scripts/replay_modules.lean`, or run `lake check`. A gate that expects a
  known-bad module to fail passes on the usage error, so match the kernel's
  message and not the exit status alone.
- `native_decide` is an error unless `trustEvalAsAxioms` is set (PR 16693).
  The declaration and its `_native` axiom exist after the error.
  `bv_decide` on `examples/bad/BvNative.lean` still elaborates without the
  option and records its axiom.
- Linear `omega` proofs report `Classical.choice` beside `propext` and
  `Quot.sound`, because `Nat.gcd.induction` now uses it; a `#guard_msgs` on
  the shorter list fails.
- `lake check` tests the axioms before it runs a kernel.
- `lean4lean` and `nanoda` left the toolchain for the time being (PR 16903).
- `collectAxioms` holds no stored axioms of imported declarations and walks
  the graph at each call: an audit of 23,201 declarations went from 30 s to
  more than 9 minutes, and one shared walk takes 19 s (gororoba-math
  `lean/AxiomAudit.lean`).
- `decide +kernel` over 65,536 pairs went from 9.0 to 13.3 GiB
  (gororoba-math).
- The compiler generates `match_N.congr_eq_N` and
  `_sparseCasesOn_N.else_eq` in each module that needs them, which a scan
  for repeated names has to accept (gororoba-math).

## 4.35

- `lake check` and `lake comparator`: kernel replay of an exported
  project in a `bwrap` sandbox, with the independent checkers
  `lean4lean`, `nanoda`, `con-leche`, `con-ron` and
  `leanchecker-paranoid` shipped in the toolchain; `leanchecker` gains
  `--from-export`.
- `Lean.reduceBool`, `Lean.reduceNat`, `Lean.ofReduceBool`,
  `Lean.ofReduceNat` and `Lean.trustCompiler` are removed, with the
  kernel's support for them. `native_decide` and `bv_decide` assert
  native evaluation through per-theorem axioms (measured:
  `NAME._native.native_decide.ax_1_1`, `NAME._native.bv_decide.ax_1_5`).
- `Decidable` is a structure over `Bool`; write instances with
  `decidable_of_bool` or `decidable_of_iff`. More equations hold by
  `rfl`.
- `vcgen` succeeds `mvcgen` for monadic program verification.
- `rwa` is redesigned; `constructor` warns when it has to choose between
  constructors; `grind` proves more `BitVec` and fixed-width integer
  goals by translation to `Nat` and `Int`, and handles homomorphisms.
- Instance search assigns instance-implicit metavariables only values of
  the expected type up to instance transparency; the option
  `backward.isDefEq.respectTransparency.instanceSearchTypes` restores the
  old behavior for a migration.

## 4.34

- Three routes to a proof of `False` closed: definitional-equality
  caching in the kernel made order-independent, the kernel's `is_prop`
  requires a sort, and a reference-counting bug in the runtime. Each
  needed a deliberately constructed input. `nanoda` caught the first.
- `bv_decide` is faster and cooperates with `grind`.
- Linter and deprecation-warning changes; Lake changes.

## 4.33

- Kernel soundness fixes: free variables in opaque values, arguments to
  phantom parameters of nested inductives, level expressions that
  normalize to `Prop`, names containing `_nested`; some survived the
  export format and so affected `comparator` without a second checker.
- A soundness fix in the module system: a `partial` definition lost its
  marking across a module boundary (#14609).
- Automatic `try?` suggestions; a more responsive editor; `Float` is no
  longer opaque.
- Lake: `requiresModuleSystem` and `allowNonModules`.

## 4.32

- The new `do` elaborator is the default.
- Lake: linter overhaul and cache improvements.
- `mvcgen'` and `grind` improvements.

## 4.31

- Transparency discipline: definitional-equality checks respect
  transparency, so `simp` and `dsimp` no longer see through a plain
  `def`; proofs that relied on it need the unfolding lemma named.
- Lake gains built-in linting (`lake lint --builtin-lint`, `--clippy`,
  `--lint-all`) with environment linters upstreamed from Batteries and
  Mathlib.
- A mechanism for deprecating modules, syntax and options.

## 4.30

- `#print axioms` works again under the module system; axiom
  dependencies are computed when the object file is written.

## Names that moved (measured on 4.35.0; the `leanchecker` row on 4.38.0-rc2)

| Old | Now | Signal |
|---|---|---|
| `cutsat` | `lia` | warning: `cutsat` has been deprecated, use `lia` instead |
| `simp_arith` | `simp +arith`, or `simp +arith +decide` where the old form relied on `decide` | error: `simp_arith` has been deprecated; it was a shorthand for `simp +arith +decide` |
| `Lean.ofReduceBool` as the mark of `native_decide` | an axiom with `_native` in its name | `#print axioms` output |
| `lean4checker` as a separate install, `leanchecker MODULE` | `lake check`; `scripts/replay_modules.lean` for named modules | `usage: leanchecker [--silent] --from-export FILE` |
| `bv_decide` without import | `import Std.Tactic.BVDecide` | the error names the import |

## Bumping a toolchain

1. Change `lean-toolchain` and the Mathlib `rev` together, to release
   tags of one version.
2. `lake update`, then `lake exe cache get`; commit
   `lake-manifest.json` with the two files.
3. Build with `--wfail` before and after, and compare the warning lists;
   a deprecation is the notice for the next removal.
4. Re-run the axiom audit and `scripts/check-examples.sh` of this skill;
   read the "Breaking Changes" section of each release crossed.
5. In a worktree that shares a `packages` tree with another checkout,
   give it its own `packages` first (gororoba-math `AGENTS.md`).
