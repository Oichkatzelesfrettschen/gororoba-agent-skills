# Lean proof engineering

Core snippets compile on Lean 4.35.0 (`../examples/good/Core.lean`,
`Advanced.lean`, `Module.lean`); Mathlib snippets compile against
Mathlib v4.35.0 (`../examples/mathlib/Structures.lean`); all measured
2026-11-15. [coverage.md](coverage.md) maps the manual's chapters to
these files. Manual chapters refer to
https://lean-lang.org/doc/reference/latest.

## Search

| Tool | Finds | Needs |
|---|---|---|
| `exact?` | a lemma that closes the goal; prints `Try this: exact ...` | core |
| `apply?` | lemmas whose conclusion matches, leaving new goals | core |
| `rw?` | rewrites that apply to the goal | core |
| `simp?`, `simp_all?` | the `simp only [...]` set that `simp` used | core |
| `grind?`, `try?` | a `grind` call with the facts it used; a first working tactic | core |
| `#check name`, `#print name`, `open X in #check` | type and definition | core |
| `#loogle`, `#leansearch`, `#moogle` | lemmas by type pattern or by words | Mathlib (LeanSearchClient); each sends the query to an outside web service |
| `rg` over `.lake/packages/mathlib/Mathlib` | names, docstrings, file layout | a fetched Mathlib |

Measured: `exact?` on `a ≤ b → a < b + 1` prints
`exact Nat.lt_succ_of_le h`; `simp?` on `xs ++ [] = xs` prints
`simp only [List.append_nil]`.

Mathlib names follow the statement: `mul_comm`, `add_le_add_left`,
`Nat.succ_le_of_lt`, `isNilpotent_iff`, hypotheses after `of`
(`lt_of_le_of_lt`), `_iff` for equivalences, the structure as namespace
(`Finset.sum_comm`). Guess the name, then confirm with `#check`.

The search commands that call a web service send the goal or query off
the machine. Use them only for statements that may leave the machine, and where the operator allows outside queries.

## Structure of a proof

```lean
theorem add_zero' (n : Nat) : n + 0 = n := by
  induction n with
  | zero => rfl
  | succ k ih => simp

theorem or_swap' (p q : Prop) (h : p ∨ q) : q ∨ p := by
  rcases h with hp | hq
  · exact Or.inr hp
  · exact Or.inl hq

theorem calc_demo (a b c : Nat) (h₁ : a = b) (h₂ : b = c) : a = c :=
  calc a = b := h₁
    _ = c := h₂
```

- `have name : stmt := by ...` for each intermediate fact; `obtain ⟨x,
  hx⟩ := h` and `rcases` to destructure; `·` to focus one goal;
  `<;>` to run a tactic on every goal produced.
- `conv => lhs; rw [...]` rewrites one side; `simp at h ⊢` names where.
- `funext`, `ext`, `congr` and Mathlib `gcongr` reduce an equation or
  inequality to its parts.
- `termination_by` names the measure of a recursive definition and
  `decreasing_by` proves it decreases.
- Lean's own default leaves `autoImplicit` on (measured:
  `def auto (x : α) := x` compiles with no declaration of `α`), which
  turns a misspelled name into a new variable. `autoImplicit = false`
  under `[leanOptions]`, as gororoba-math sets it, makes it an error.

## Automation ladder

| Goal shape | Tactic | Needs | Note |
|---|---|---|---|
| closed, decidable | `rfl`, `decide` | core | `decide` needs the instance to reduce in the kernel within `maxRecDepth` |
| closed, large | `decide +kernel` | core | kernel evaluation only; no axiom |
| rewriting to normal form | `simp`, `simp [lemmas]`, `simp only`, `simp_all`, `simp +arith` | core | `simp_arith` is an error now; write `simp +arith` (measured) |
| linear arithmetic over `Nat` and `Int` | `omega`, `lia` | core | `cutsat` is deprecated in favor of `lia` (measured); `lia` and, from 4.38, linear `omega` proofs report `Classical.choice` |
| congruence closure with arithmetic and case splits | `grind` | core | uses `Classical.choice`; `grind?` shows the facts |
| bit-vectors | `bv_decide` | `import Std.Tactic.BVDecide` | adds a native-evaluation axiom; see [trust.md](trust.md) |
| numerals | `norm_num` | Mathlib | with extensions for primes, powers, divisibility |
| commutative (semi)ring identities | `ring`, `ring_nf` | Mathlib | `noncomm_ring` for non-commutative rings |
| linear ordered fields | `linarith`, `nlinarith` | Mathlib | `nlinarith` multiplies hypotheses pairwise |
| sign goals | `positivity` | Mathlib | `0 ≤ e`, `0 < e`, `e ≠ 0` |
| monotonicity | `gcongr` | Mathlib | `a ≤ b → a + c ≤ b + c` |
| field equations | `field_simp` then `ring` | Mathlib | needs the nonzero hypotheses in scope |
| casts | `norm_cast`, `push_cast`, `exact_mod_cast` | core and Mathlib | |
| general search | `aesop` | Mathlib (aesop) | rule sets by attribute |
| function properties | `fun_prop` | Mathlib | continuity, differentiability, measurability |

Each of the Mathlib rows above compiled on a one-line example over ℝ, ℚ
or ℤ in the measured run.

## Definitions, structures, classes

```lean
structure Pt where
  x : Nat
  y : Nat
deriving Repr, DecidableEq

def Pt.swap (p : Pt) : Pt := { p with x := p.y, y := p.x }
@[simp] theorem Pt.swap_swap (p : Pt) : p.swap.swap = p := by cases p; rfl

class Magma (α : Type u) where
  op : α → α → α
instance : Magma Nat where
  op := Nat.add
```

- A `def` unfolds at default transparency; `simp` and `dsimp` work at
  reducible transparency and leave it folded, so give a definition its
  `@[simp]` lemmas or unfold it by name (notes 4.31, "Transparency and
  Defeq Discipline").
- 4.35 defines `Decidable` as a structure over `Bool`; write instances
  with `decidable_of_iff` or `decidable_of_bool`, since the constructors
  `isTrue` and `isFalse` are no longer the definition (notes 4.35).
- Bundle with `structure`, parametrize with `class`; reuse Mathlib's
  hierarchy (`Ring`, `Module`, `Algebra`) and state a theorem at the
  weakest class its proof uses.
- `noncomputable` marks a definition that uses choice; `private` and
  `protected` scope names; `@[ext]`, `@[simps]`, `@[to_additive]`
  generate the routine lemmas in Mathlib.
- A module docstring `/-! ... -/` states the conventions of the file; a
  declaration docstring `/-- ... -/` states what it defines.

## Metaprogramming, quotients, universes, class design

Each construct below is compiled in `../examples/good/Advanced.lean`.

- **Macros.** `macro "twice! " x:term : term => \`(($x) + ($x))`
  rewrites syntax to syntax. A macro that takes a term swallows what
  follows it, so `(twice! 3) = 6` needs its parentheses (measured: the
  unparenthesized form elaborates `3 = 6` as the argument).
- **Elaborated commands.** `elab "#axiom_count " id:ident : command => do
  ...` runs in `CommandElabM`; `liftCoreM` reaches `collectAxioms`,
  the function behind `#print axioms` and behind gororoba-math's
  `#audit_axioms`. `logInfo` reports and `throwError` fails the build.
- **Elaborated tactics.** `elab "name" : tactic => do evalTactic (←
  \`(tactic| first | rfl | omega))` composes existing tactics; `macro`
  suffices when no monadic code is needed.
- **Trust.** Metaprograms run arbitrary code at build time and can add
  declarations (`addDecl`); [trust.md](trust.md) shows one that adds
  `False`. Read every `elab` of a dependency that is not Mathlib or
  core, or rely on kernel replay.
- **Quotients.** A `Setoid` instance, `Quotient s`, `Quotient.mk`,
  `Quotient.lift f h` with the proof `h` that `f` respects the
  relation, and `Quotient.sound` to equate classes. A proof by
  `Quotient.sound` depends on `propext` and `Quot.sound` (measured).
- **Universes.** `universe u v`, `structure Box (α : Type u) : Type u`,
  and functions polymorphic in both. `Type u` and `Sort u` differ:
  `Sort 0` is `Prop`. An unexpected `max u v` in an error means two
  universe variables were unified by a definition's shape.
- **Classes.** `class C (α : Type u) extends B α` builds a hierarchy;
  `outParam` marks an argument that resolution computes from the others;
  `instance (priority := low)` orders overlapping instances. State an
  instance once per structure and derive the rest, since two unequal
  paths to one instance (a diamond) fail `rfl` later.
- **Mutual and nested inductives.** `mutual ... end` around the
  declarations.

## Module system

```lean
module
public import Init.Data.Nat.Basic
public section
@[expose] def double (n : Nat) : Nat := n + n
theorem double_eq (n : Nat) : double n = 2 * n := by unfold double; omega
```

- A file that begins with `module` exports only what is `public`; a
  plain `import` is private to the file, `public import` re-exports,
  `meta import` serves compile-time code, and `import all` opens another
  module's private scope (manual, "Source Files and Modules").
- A `def` body is hidden from importers unless marked `@[expose]`, so a
  downstream `rfl` or `decide` that needs the body fails until it is.
  Theorem bodies are never exported.
- A `module` file imports only modules; Mathlib v4.35.0 files are
  modules (measured: `Mathlib/Algebra/Quaternion.lean` starts with
  `module`), and a non-module file can still import them. The package
  options `requiresModuleSystem` and `allowNonModules` (4.33) control
  the warning for that mix.
- `#print axioms` works under the module system from 4.30 on (notes).

## Reading an error

| Message | Usual cause | First step |
|---|---|---|
| `unknown identifier` / `Unknown constant` | wrong name, missing import or `open` | `#check` candidates; search the name fragment |
| `type mismatch` | a coercion, an implicit argument or a universe differs | `set_option pp.explicit true in`; `#check @f` |
| `failed to synthesize` an instance | missing hypothesis `[inst]`, or the wrong structure | `#synth C T`; add the instance argument |
| `unsolved goals` | the tactic block ended early | read the goal it prints; add the missing case |
| `(deterministic) timeout` at `whnf`, `isDefEq` or `simp` | unfolding too much; a slow instance path | [performance.md](performance.md) |
| `maximum recursion depth has been reached` | deep term or `decide` | `set_option maxRecDepth N in`, or `decide +kernel` |
| `The rfl tactic failed` on a definition from another module | the body is not exposed | `@[expose]`, or prove a lemma where it is defined |
| `declaration uses sorry` | a `sorry`, or a term the elaborator replaced after an error | fix the first error above it |
| `motive is not type correct` | `rw` under a dependent type | `simp only`, `conv`, or generalize first |
| `please include import Std.Tactic.BVDecide` | a tactic that lives outside the prelude | add the import it names |
