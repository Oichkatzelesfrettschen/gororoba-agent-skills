# Lean libraries for hypercomplex, nilpotent, zero-divisor and p-adic mathematics

Measured against Mathlib at tag v4.35.0 (commit 56a00585) in the package
tree of gororoba-math on 2026-11-15. "Files" counts Mathlib files that
mention the name (`git grep -l`). Every name in a code span in the
"compiles" rows elaborated in `../examples/mathlib/Structures.lean`.
Packages outside the manifest are named with their evidence class.

## What the manifest holds

Mathlib v4.35.0 brings `batteries`, `aesop`, `Qq`, `plausible`
(property testing), `proofwidgets`, `importGraph`, `LeanSearchClient`
and `Cli`. Core Lean adds `Std` (`Std.Tactic.BVDecide`, hash maps,
`Std.Do`).

## Hypercomplex algebras

| Structure | Mathlib home | Files | Compiles |
|---|---|---|---|
| Quaternions over a commutative ring, with parameters | `Mathlib/Algebra/Quaternion.lean`, `QuaternionBasis.lean`; `Mathlib/Analysis/Quaternion.lean` | 8 | `ℍ[ℚ]`, `star_mul`; `Quaternion.normSq_def`, `star_mul_self`, `normSq_eq_zero` exist in the file |
| Dual quaternions | `Mathlib/Algebra/DualQuaternion.lean` | | file present |
| Dual numbers `R[ε]` | `Mathlib/Algebra/DualNumber.lean`, `RingTheory/DualNumber.lean` | 7 | `DualNumber.eps_mul_eps` |
| Trivial square-zero extensions | `Mathlib/Algebra/TrivSqZeroExt/` | 14 | |
| Quadratic algebras `R[X]/(X² − aX − b)`: complex, dual and split-complex numbers as instances | `Mathlib/Algebra/QuadraticAlgebra/` (`Defs`, `Basic`, `NormDeterminant`, `Discriminant`, `IsQuadraticExtension`) | 9 | |
| Clifford algebras of a quadratic form | `Mathlib/LinearAlgebra/CliffordAlgebra/` (`Basic`, `Equivs`, `Even`, `EvenEquiv`, `Grading`, `Conjugation`, `Contraction`, `SpinGroup`, `Star`, `BaseChange`) | 16 | `CliffordAlgebra.ι_sq_scalar` |
| Exterior algebra | `Mathlib/LinearAlgebra/ExteriorAlgebra/` | 12 | |
| Gaussian and quadratic integers | `Mathlib/NumberTheory/Zsqrtd/` (`GaussianInt`) | 11 | |
| **Cayley-Dickson construction, octonions, sedenions, composition algebras** | none | 0 | |

The last row is the ground gororoba-math covers itself: `lean/GororobaMath/CayleyDickson`
(`Basic`, `Tower`, `TowerModule`, `TwoTerm`, `TwoTermNullity`,
`TwoTermRecursion`). Its `Basic.lean` (read at gororoba-math 22f01f6)
defines `CayleyDickson A` as pairs over a ring `A` with a star, under
`(a, b) * (c, d) = (a * c - star d * b, d * a + b * star c)`, assumes
`NonAssocRing A` and `StarRing A`, proves the double is again a
`NonAssocRing` with `StarRing`, and names the Python and Rocq
definitions that fix the same signs. It is a `module` file with
`public import Mathlib`. `CliffordAlgebra/Equivs.lean` holds
`CliffordAlgebraComplex.equiv` and its neighbors, which relate
low-dimensional Clifford algebras to ℂ and other familiar rings, a
Mathlib-side comparison for the first doubling steps.

GitHub repository searches restricted to Lean sources on 2026-11-15
found small projects on these subjects, none read or built here, each a
lead to open before use: `ehrlich-b/composition-algebras` (Euclidean
composition algebras over ℝ and Hurwitz's theorem, by its description),
`hxrdxkxvxd/octonion-rank` (tensor rank of octonion multiplication),
`agourakis82/foldlaw` and
`pchavez2029/framework-independent-zero-divisors` (Cayley-Dickson
basis and zero-divisor patterns), `marozols/clifford-project` (the
single-qudit Clifford group), `ANR-FALSE/PadicAnalysis` and
`ANR-FALSE/PadicModForms` (p-adic analysis and modular forms). Each has
at most 6 stars; none is in Mathlib.

## Non-associative structure

| Notion | Mathlib | Compiles |
|---|---|---|
| Rings without associativity or unit | `NonUnitalNonAssocRing`, `NonAssocRing`, `NonUnitalNonAssocSemiring` in `Mathlib/Algebra/Ring/Defs.lean`; 113 files mention `NonAssocRing` | `@NonUnitalNonAssocRing` |
| Involutions | `StarRing`, `StarMul`, `Mathlib/Algebra/Star/` (27 files; `CHSH.lean` proves the CHSH and Tsirelson inequalities in a star algebra) | `star_mul` |
| Jordan identities | `IsJordan`, `IsCommJordan` in `Mathlib/Algebra/Jordan/Basic.lean`; `Mathlib/Algebra/Symmetrized.lean` | `@IsCommJordan` |
| Lie algebras | `Mathlib/Algebra/Lie/` (57 files: `Nilpotent`, `Engel`, `Solvable`, `Killing`, `CartanSubalgebra`, `Classical`, `Semisimple/`, `Weights/`) | |
| Lie-admissible and pre-Lie | `Mathlib/Algebra/NonAssoc/LieAdmissible`, `PreLie` | |
| Derivations | `Mathlib/RingTheory/Derivation/` | |
| The associator `(x * y) * z - x * (y * z)` | `associator` in `Mathlib/Algebra/Ring/Associator.lean`, also as an additive trilinear map | |
| Alternative algebras | no class of that name in `Mathlib/Algebra` | |

`GororobaMath.CayleyDickson` uses `NonAssocRing` with `StarRing`
for every level, since, as its docstring says, the double of an
associative ring is associative only when the ring is commutative and
the double of the octonions is not alternative. Alternativity and
power-associativity are therefore theorems about a level, never instance
assumptions.

## Nilpotents and zero divisors

| Notion | Mathlib | Files | Compiles |
|---|---|---|---|
| Nilpotent element | `IsNilpotent`, `Mathlib/RingTheory/Nilpotent/` (`Defs`, `Basic`, `Lemmas`, `Exp`) | 74 | `⟨2, h⟩ : IsNilpotent x` |
| Reduced ring | `IsReduced` | 81 | `IsNilpotent.eq_zero` |
| Nilradical | `nilradical` | 22 | |
| No zero divisors | `NoZeroDivisors`, `IsDomain` | 183 | `mul_eq_zero` |
| The monoid of non-zero-divisors | `nonZeroDivisors R`, `Mathlib/Algebra/GroupWithZero/NonZeroDivisors.lean` | 167 | `mem_nonZeroDivisors_iff` |
| Regular elements | `IsLeftRegular`, `IsRegular`, `IsSMulRegular` | | |
| Nilpotent endomorphisms and matrices | `Module.End` with `IsNilpotent`; `LinearAlgebra/Eigenspace` | 9 | |

`mem_nonZeroDivisors_iff` gives both the left and the right condition at
v4.35.0 (the example uses its second component), which matters in a
non-commutative or non-associative setting: state which side a zero
divisor acts on.

## p-adic numbers, valuations, Witt vectors

| Notion | Mathlib | Files | Compiles |
|---|---|---|---|
| `ℚ_[p]`, `ℤ_[p]`, norm, valuation | `Mathlib/NumberTheory/Padics/` (`PadicNumbers`, `PadicIntegers`, `PadicNorm`, `PadicVal/`, `Hensel`, `RingHoms`, `MahlerBasis`, `LocalField`, `ProperSpace`, `WithVal`, `AddChar`, `Complex`, `Measure/`) | 32 | `PadicInt.norm_le_one` |
| Witt vectors | `Mathlib/RingTheory/WittVector/` (20 files: `Frobenius`, `Verschiebung`, `Teichmuller`, `Truncated`, `Compare`, `DiscreteValuationRing`, `Isocrystal`) | 22 | `@WittVector` |
| Valuations | `Mathlib/RingTheory/Valuation/` | 79 | |
| Adic completion | `Mathlib/RingTheory/AdicCompletion/` | 24 | |
| Perfectoid, perfection | `Mathlib/RingTheory/Perfectoid/`, `Perfection.lean` | 4 | |
| `ZMod n` | `Mathlib/Data/ZMod/` | 161 | |

A prime is an instance argument: `(p : ℕ) [Fact p.Prime]`.

## High-dimensional and combinatorial

| Notion | Mathlib |
|---|---|
| Hamming distance and norm | `Mathlib/InformationTheory/Hamming.lean` |
| Finite-dimensional vector spaces, matrices, tensor products | `Mathlib/LinearAlgebra/` |
| Inner product and Hilbert spaces | `Mathlib/Analysis/InnerProductSpace/` |
| C*-algebras | `Mathlib/Analysis/CStarAlgebra/` (36 files mention `StarRing`) |

In the gororoba repositories the word "hyperdimensional" names Rust modules of
gororoba-open (`crates/algebra_experimental/src/hyperdimensional_bridge.rs`,
"Hyperdimensional Lattice and Dimensional Bridge Unification";
`speculative.rs`; two `quantum_core` manifold examples), which is
higher-dimensional algebra and geometry, and it occurs in no file of
gororoba-math or gororoba-quantum (`git grep -i`, 2026-11-15; only the
first lines of those files were read). The rows above are the Mathlib
vocabulary such statements would use: lattices under
`Mathlib/Algebra/Module/ZLattice` and `Mathlib/Order/Lattice.lean`
are two different notions, so name which is meant.

## How often the gororoba repositories name each subject

Files matching each word, case-insensitive, in gororoba-math,
gororoba-quantum and gororoba-open on 2026-11-15: sedenion 160, 381,
560; octonion 141, 327, 320; zero divisor 73, 427, 318; quaternion 87,
222, 203; Clifford 4, 225, 85; nilpotent 19, 73, 24; p-adic 0, 38, 54.
gororoba-math, the proof repository, names p-adic numbers in no file and
Clifford algebras in 4, while the research repositories name both often;
Mathlib already has the vocabulary for both.

## Packages outside the manifest

None was fetched or built here; each line is `hypothesis:` until a
compatible revision is pinned and built on v4.35.0.

- `lean4lean` and `nanoda`: independent kernels. 4.35 ships both in the
  toolchain; 4.38.0-rc2 ships neither (measured), and bundles `con-leche`
  and `con-ron`.
- Recalled, not searched or opened: `doc-gen4` (API documentation for a
  Lake package), `PhysLean` (physics over Mathlib), `Duper` and
  `LeanHammer` (automation), and the FLT project (p-adic and analytic
  infrastructure over Mathlib).

A package enters a project by a `[[require]]` with a release `rev` whose
`lean-toolchain` equals the project's; a mismatch rebuilds Mathlib from
source or fails. Check the package's manifest before `lake update`.

## Choosing

- A statement already in Mathlib's vocabulary (quaternions, Clifford,
  nilpotent, p-adic): use Mathlib's structure and names, and state the
  result at the generality its proof has.
- A Cayley-Dickson statement: `GororobaMath.CayleyDickson`, with the
  convention its module docstring fixes; add the Mathlib bridge as a
  separate theorem (for level 2, to `ℍ[R]`).
- The same statement needed in Rocq: gororoba-math's Rocq trees hold the
  Cayley-Dickson side; Mathlib is the richer home for p-adics.
