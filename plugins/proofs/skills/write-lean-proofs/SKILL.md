---
name: write-lean-proofs
description: Lean 4 and Mathlib proof work at Lean 4.38 and Lake 5 - elan and lean-toolchain pinning, lakefile.toml, lake build with warnings as errors, the Mathlib cache, the verdict rule (warning-free build, print axioms, kernel replay, lake check, comparator), the constructs that widen the trusted base (sorry, native_decide, axioms, implemented_by, debug.skipKernelTC), library search, the automation ladder (simp, grind, omega, lia, decide, norm_num, ring, linarith, positivity, aesop), the module system, heartbeats and profiling, the 4.30 to 4.38 changes, and the Mathlib homes of quaternions, Clifford and dual-number algebras, nilpotents, zero divisors, p-adics and Witt vectors. Use when writing, repairing, reviewing, auditing, porting or speeding up .lean files, bumping a toolchain, choosing a Mathlib structure, or judging whether a Lean theorem is proved.
---

# Write Lean proofs

The verdict rule and the examples were run on Lean 4.38.0-rc2 with Lake
5.0.0 and Mathlib on 2026-12-25. Other measurements date from Lean 4.35.0
(2026-11-15), or are quoted from the Lean reference manual or the release
notes; each reference file marks which. Read
`lean --version` and the project's `lean-toolchain` first. On another
version run `sh scripts/check-examples.sh`: a failing example names the
row that moved.

## Verdict rule

A theorem is proved when all four hold:

1. `lake build --wfail` builds its module with no warning and no error.
   A plain `lake build` exits 0 on a file whose theorem is `sorry`
   (measured): the `declaration uses sorry` warning is the only signal.
   A bare `lake build` compiles the default targets only, so a module
   outside them is named as a target.
2. `#print axioms NAME` lists nothing outside `propext`,
   `Classical.choice` and `Quot.sound`, or outside the project's recorded
   list. `sorryAx` means an incomplete proof; a name containing `_native`
   means native evaluation; any other name is a declared axiom.
3. The compiled objects replay through a kernel in a separate process:
   `lake check` (Linux with `bwrap`, or macOS), or, after `lake build`,
   `lake env lean --run SKILL_DIR/scripts/replay_modules.lean MODULE...`
   over **every module of the project that holds a declaration**. The
   driver replays each named module and assumes its imports, so it accepts
   a theorem that rests on a corrupt declaration one import away
   (measured: `examples/replay`, `Replay.Uses`); a root module's name
   replays the root alone. It prints `PASS` or `FAIL` per module and exits
   1 on a failure. `leanchecker MODULE`, the command up to Lean 4.37, is
   gone: from 4.38 `leanchecker` reads an export alone and answers a
   module name with a usage error and exit 1, which is no verdict. Replay
   catches what rules 1 and 2 cannot see: a
   declaration of type `False`, added by a metaprogram under
   `debug.skipKernelTC`, builds with `--wfail` and shows no axiom.
   While rule 3 is `not run`, the report says "builds and audits clean",
   never "proved".
4. The statement says what was meant: `#check` it with implicit arguments
   shown, read each definition it mentions, evaluate an instance, and
   confirm that the hypotheses can all hold at once. For a result others
   will rely on, write the statement in a short challenge file and let
   `lake comparator` prove the long development matches it
   ([references/comparator.md](references/comparator.md)).

A text search for `sorry` or `axiom` is a lint beside these checks. It
misses `native_decide`, imported files, macros that expand to `sorry`
and options set on the command line or in the lakefile.

## Working loop

1. Fix the statement first. `ℕ` subtraction truncates, `/` on `ℕ` and
   `ℤ` floors, `x⁻¹` at zero is zero in Mathlib fields, and a coercion
   arrow changes which subtraction is meant.
2. Search before proving ([references/proof-engineering.md](references/proof-engineering.md),
   "Search"): `exact?`, `apply?`, `rw?`, `simp?`, then the names Mathlib
   would give the lemma.
3. Prove in small compiled steps with `have` and structured cases; check
   one file with `lake lean FILE` (it builds the imports first;
   `lake env lean FILE` uses whatever is already built).
4. Climb the automation ladder: `rfl` and `decide`; `simp` with named
   lemmas; `omega` or `lia` for linear integer arithmetic; `grind`;
   with Mathlib `norm_num`, `ring`, `linarith`, `nlinarith`,
   `positivity`, `gcongr`, `field_simp`, `aesop`.
5. Replace each `simp` that closes a goal mid-proof by the `simp only
   [...]` that `simp?` prints, so a later lemma change cannot move it.
6. Run the verdict rule. Report each skipped check as `not run` with the
   reason.

## Boundaries that protect soundness

- Never add `sorry`, `axiom`, `native_decide`, `@[implemented_by]`,
  `@[extern]`, `unsafe` code behind a safe signature, or
  `debug.skipKernelTC` to make a proof pass, and never set
  `trustEvalAsAxioms`, without which 4.38 refuses `native_decide`. `native_decide` trusts the
  compiler and every `implemented_by` in scope:
  `examples/bad/NativeFalse.lean` proves `False` with it (measured).
- A theorem about a definition that carries `@[implemented_by]`,
  `@[extern]` or `@[csimp]` is a theorem about the body the kernel sees.
  It says nothing about what the compiled code computes
  (`implemented_by` and `extern` take no proof), and no axiom report or
  replay shows the attribute. For a claim about what runs, search the
  sources for those attributes and read each one.
- A timeout is repaired by a smaller problem, a better lemma or
  `decide +kernel`; replacing `decide` by `native_decide` trades a
  timeout for an axiom.
- A statement is never weakened to fit a proof. A blocked proof stays on
  its branch with the goal and the failed attempts recorded.
- A raised `maxHeartbeats` is scoped to one declaration with
  `set_option ... in` and carries the measured count; a file-wide or
  lakefile-wide raise hides the next regression.
- Toolchain, Mathlib revision and `lake-manifest.json` move together, on
  release tags, never on `master` or `nightly` for a retained result.

## In gororoba-math

Its `AGENTS.md` governs: the library depends only on `propext`,
`Classical.choice` and `Quot.sound`; `main` holds no `sorry`, no
`native_decide` and no declared axiom outside `lean/AuditFixture.lean`
(a challenge module holds `sorry` by design) and no `debug.skipKernelTC`
outside `lean/ReplayFixture.lean`;
the build is `lake build --wfail`; `sh ci/check.sh` audits every tracked
module with `#audit_axioms`; `autoImplicit` is off; `lean/.lake` is a
link to a tree outside the checkout, one `build/` per worktree. Read its
"Toolchain and build tree" section before any `lake update`. The audit
is an allow-list, so it rejects `_native` axioms too. The
gate also replays each tracked library module through
`ci/replay_modules.lean`, several processes at once, keeps the root file to imports and rejects a library import
of another library of the package, so a green `ci/check.sh` there covers
rules 1 to 3. A pull request merges on the `quick` workflow of that
guide; the full gate runs on a push to `main`, nightly and on dispatch. By hand, rule 3 is one tracked module per call and never
the root `GororobaMath`, on a host with 8 GB free.

## References

| Read | Before |
|---|---|
| [references/toolchain.md](references/toolchain.md) | invoking `lake` or `lean`, editing `lakefile.toml`, bumping the toolchain, using the Mathlib cache |
| [references/trust.md](references/trust.md) | claiming a theorem is proved, reviewing a proof, adding an option, attribute or axiom |
| [references/comparator.md](references/comparator.md) | publishing or receiving a result whose statement must be audited apart from its proof; structuring a large library |
| [references/proof-engineering.md](references/proof-engineering.md) | searching Mathlib, choosing tactics, structuring definitions, using the module system |
| [references/performance.md](references/performance.md) | a timeout, a slow build, a heartbeat or memory limit |
| [references/strategy.md](references/strategy.md) | stating a theorem others will cite, reviewing a statement, choosing between a general proof and an evaluated instance, sizing a host, a batch or a gate from measured unit costs, building through a remote host or workers |
| [references/large-scale-replay.md](references/large-scale-replay.md) | replaying or exporting a project of thousands of modules, running `leanexport`, `con-leche`, `con-ron` or `nanoda_bin`, reading a checker's exit status, choosing a host or cloud machine for a Lean job |
| [references/versions.md](references/versions.md) | moving between Lean 4.30 and 4.38, reading a deprecation |
| [references/commands-generated.md](references/commands-generated.md) | needing the exact option list of `lean` or a `lake` command |
| [references/libraries.md](references/libraries.md) | choosing a Mathlib structure for quaternions, Clifford or dual-number algebras, non-associative rings, nilpotents, zero divisors, p-adics or Witt vectors |
| [references/coverage.md](references/coverage.md) | asking whether a manual chapter is covered here or only in the manual |
| [references/mined-claims.md](references/mined-claims.md) | weighing advice from another Lean skill or tutorial |

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).

