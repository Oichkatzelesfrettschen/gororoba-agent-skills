---
name: write-rocq-proofs
description: Rocq Prover (formerly Coq) proof work at Rocq 9.3 - the rocq command line, _RocqProject, rocq makefile and dune rocq.theory builds, warning sets, the verdict rule (full compile, Print Assumptions, rocq check), the commands and flags that widen the trusted base (-vos, Admitted, bypass_check, -type-in-type, -impredicative-set), search, the automation ladder (lia, nia, ring, field, lra, congruence), SSReflect and MathComp 2.6, Ltac2, Equations, timing and profiling, the 9.0 to 9.3 changes, and the opam libraries for quaternions, Clifford and hypercomplex algebras, p-adic and real analysis. Use when writing, repairing, reviewing, auditing, porting or speeding up .v files, choosing a Rocq library, or judging whether a Rocq theorem is proved.
---

# Write Rocq proofs

Every command and flag here was run on Rocq 9.3.0 (OCaml 5.5.1) with
rocq-stdlib 9.2.0, MathComp 2.6.0, Equations 1.3.2 and dune 3.23.1 on
2026-11-15, or is quoted from the 9.3 reference manual; each reference file
marks which. Read `rocq --version` first. On another version run
`sh scripts/check-examples.sh`: a failing example names the row that moved.

## Verdict rule

A theorem is proved when all four hold:

1. `rocq compile` wrote the `.vo` of its file and exited 0, with the
   project's warning set. A `-vos` build is no verdict: it skips opaque
   proofs, and `rocq c -vos` exits 0 on `Lemma wrong : 1 = 2. Proof.
   reflexivity. Qed.` (measured, `examples/bad/false_qed.v`).
2. `Print Assumptions NAME.` prints `Closed under the global context`,
   or only axioms on the project's recorded list. Run it a second time
   after `Set Printing All Assumptions.` (9.3): that report must hold no
   `Theory:` line. With the flag on, a theorem that mentions equality
   prints `eq relies on indices not mattering.` under `Axioms:` in
   place of the closed line (measured on `1 = 1`); that entry describes
   the standard library's `eq` and is expected.
3. `rocq check -silent -o`, run without `-impredicative-set`,
   `-admit` or `-norec`, re-checks the `.vo` that step 1 wrote; its summary
   reads `Theory: Set is predicative` and `Theory: Rewrite rules are not
   allowed`, and lists no axiom, type-in-type constant, unguarded
   fixpoint or assumed-positive inductive beyond that list. Rule 3 is the
   check at its default conversion. A check given
   `-bytecode-compiler yes` converts `vm_compute` steps with the bytecode
   machine the compiler ran: it is an iteration or push-tier check,
   reported under that name and never as rule 3
   ([references/performance.md](references/performance.md): a check of
   record keeps the default; [references/strategy.md](references/strategy.md)).
4. The statement says what was meant: `Check` it, `Locate` its notations,
   `Compute` one instance, and `Fail` a deliberately wrong variant.

A text search for `Admitted` or `Axiom` is a lint that runs beside these
checks. It misses `Parameter`, `Conjecture`, `#[bypass_check(...)]`,
command-line flags and every imported file.

## Working loop

1. Fix the statement and its conventions first. `nat` subtraction truncates
   and `/` on `nat` and `Z` floors; a hypothesis set that no value
   satisfies proves anything.
2. Search before proving ([references/proof-engineering.md](references/proof-engineering.md),
   "Search"). Batch queries in a scratch file and run
   `rocq repl -q -batch -l queries.v` with the project's `-Q`/`-R` options.
3. Prove in small compiled steps. Open with `Proof.`, structure with
   bullets, name what you introduce, and end with `Qed.`; `Defined.` only
   for a term that later proofs must compute with.
4. Climb the automation ladder before writing a manual proof: `reflexivity`
   or `easy`; `lia` (linear over nat, Z, N, positive); `nia` (nonlinear,
   incomplete); `ring` and `field`; `lra` and `nra` over R and Q;
   `congruence`; `tauto`, `intuition`, `firstorder`; `auto`/`eauto with
   DB`; a decision procedure run by `vm_compute`.
5. Run the verdict rule. Report each skipped check as `not run` with the
   reason.

## Boundaries that protect soundness

- Never add `Axiom`, `Parameter`, `Admitted`, `admit`, `Unset Guard
  Checking`, `Unset Positivity Checking`, `Unset Universe Checking`,
  `#[bypass_check(...)]`, `-type-in-type`, `-impredicative-set` or
  `-allow-rewrite-rules` to make a proof pass. Each is visible to the
  verdict rule and each changes what the theorem means
  ([references/trust.md](references/trust.md)).
- A statement is never weakened to fit a proof. A blocked proof stays on its
  branch with the goal and the failed attempts recorded.
- Stdlib axioms are a per-project decision: `classic`,
  `functional_extensionality_dep`, `Eqdep.Eq_rect_eq.eq_rect_eq` (which
  `dependent destruction` brings in) and the two axioms under `Reals`
  each appear in `Print Assumptions` and belong on the project's list or
  out of the proof.
- Silencing a warning hides a migration signal. Fix the cause, or disable
  one named warning for one command with `#[warnings="-name"]`.

## In gororoba-math

Its `AGENTS.md` governs: sources listed in the tree's `_RocqProject`;
all three trees (`rocq/open`, `rocq/quantum`, `rocq/delegation`) under
`-w all,+default` (`rocq/k2-instances` and `rocq/iso-lift-columns` have
nightly gates of their own), so every warning prints and the default set fails the
build; `ci/rocq_warning_pairs.py` comparing the printed (source,
warning) pairs with `ci/rocq-warnings/allowed.tsv`, where a new warning
name is the repository owner's decision; no `Admitted` or `admit`; axioms compared
with `kernel-assumptions.txt`; and `sh ci/check_rocq.sh` on a commit.
The retained replays of gororoba-quantum keep their own `-w @all`, which
names no warning set.
A source that a retained record cites by sha256 keeps its bytes;
`git grep` the digest in gororoba-quantum and gororoba-open before an edit.
The compile and checker argument vectors are an evidence contract with
gororoba-open, so a flag from this skill enters them only by the route that
guide describes.

## References

| Read | Before |
|---|---|
| [references/toolchain.md](references/toolchain.md) | invoking `rocq`, writing `_RocqProject` or dune files, choosing warning flags, installing with opam |
| [references/trust.md](references/trust.md) | claiming a theorem is proved, reviewing a proof, adding any flag or axiom |
| [references/proof-engineering.md](references/proof-engineering.md) | searching the library, choosing tactics, using SSReflect, Ltac2, Equations, universes or SProp |
| [references/performance.md](references/performance.md) | timing, profiling or speeding up a file or a build |
| [references/strategy.md](references/strategy.md) | designing a certificate, placing a statement between Rocq and Lean, writing an instance bridge, reviewing a statement, sizing the gate or the switch from measured costs, choosing a host for the gate |
| [references/versions.md](references/versions.md) | porting from Coq 8.x or between 9.0 and 9.3, reading a deprecation |
| the skill `extract-verified-rocq-code` | extracting code to OCaml, C, Wasm or Rust, or touching `rocq/open/extraction` and its golden files |
| [references/commands-generated.md](references/commands-generated.md) | needing the exact option list of a `rocq` subcommand |
| [references/libraries.md](references/libraries.md) | adding an opam library (which ones build on 9.3.0, measured); choosing a library for linear algebra and quantum circuits, quaternions, Clifford or Cayley-Dickson algebras, nilpotents, zero divisors, p-adics, reals or finite algebra |
| [references/coverage.md](references/coverage.md) | asking whether a manual chapter is covered here or only in the manual |
| [references/mined-claims.md](references/mined-claims.md) | weighing advice from another Rocq skill or tutorial |

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
