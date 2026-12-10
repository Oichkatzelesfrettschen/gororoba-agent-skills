# Rocq libraries for hypercomplex, nilpotent, zero-divisor, p-adic and real mathematics

Two measurements stand behind this file. The installed set was read on
an opam switch `rocq-9.3` on 2026-11-15. The build
verdicts were measured on 2026-11-17 on a second x86-64 machine, in a copy
of that switch (Rocq 9.3.0, OCaml 5.5.1, Stdlib 9.2.0; repositories
`default` and `rocq-released` fetched that day, and one local port
repository of patched packages) whose invariant fixes `rocq-core` 9.3.0,
`ocaml-base-compiler` 5.5.1 and `rocq-stdlib` 9.2.0, one `opam install`
per package:

- **builds**: the install exits 0 and `rocq --print-version` still reads
  9.3.0.
- **refused**: the solver finds no plan under the invariant; the cell
  names the bound that excludes 9.3.
- **fails**: a plan exists and the compile stops; the cell quotes the
  first error.

The invariant is what gives "builds" its meaning. Without it
`opam install PKG` answers by downgrading Rocq: in a first pass the
request for `coq-mathcomp-algebra-tactics` moved the copy from Rocq
9.3.0 to 9.1.1, Stdlib 9.2.0 to 9.0.0 and `mathcomp-boot` 2.6.0 to
2.5.0, exit 0; later requests moved Rocq to 9.2.0, back to 9.1.1 and to
9.0.1, and OCaml to 5.4.1, so every later "ok" of that pass was a result
on some older Rocq. So a dry-run plan (`opam install --dry-run
--show-actions`) proves nothing about 9.3 until its action list is read
for a `rocq-core` or `coq` line, and a library is added in a copy of
the switch after `opam switch set-invariant`. Synopses are the packages'
own.

## What the switch holds (installed, compiled, in use)

| Package | Version | Use |
|---|---|---|
| rocq-core, rocq-stdlib | 9.3.0, 9.2.0 | prelude; Arith, ZArith, QArith, Reals, Lists, Lia, Lra, Ring, Field |
| rocq-mathcomp-boot, -order, -algebra, -field, -finite-group, -solvable | 2.6.0 | SSReflect; orders; rings, matrices, polynomials; field extensions and Galois; finite groups; nilpotent and solvable groups |
| rocq-hierarchy-builder, rocq-elpi | 1.10.3, 3.5.1 | structure declaration; Elpi |
| rocq-equations | 1.3.2+9.3 | dependent pattern matching, well-founded recursion |
| coq-flocq | 4.2.2 | floating-point formalization |
| coq-ext-lib | 0.13.2 | monads and general structures |
| rocq-micromega-plugin | 1.1.1 | `lia`, `lra`, `nia`, `nra` |

The top level of `mathcomp/algebra` at 2.6.0 holds the files `algebra`, `archimedean`,
`arithmetic_tactic`, `binnums`, `countalg`, `field_tactic`, `finalg`,
`fraction`, `intdiv`, `interval`, `interval_inference`, `lra`,
`matrix`, `mxalgebra`, `mxpoly`, `mxred`, `poly`, `polydiv`, `polyXY`,
`qpoly`, `rat`, `ring`, `ring_quotient`, `ring_tactic`, `sesquilinear`,
`spectral`, `ssrint`, `tensor`, `vector`, `zmodp`; the structure
hierarchy itself (`ssralg` and its neighbors) sits in its
`algebraic_hierarchy` subdirectory.

A description that goes beyond a package's opam synopsis (what
real-closed, CoqEAL, geometric-algebra or coq-robot contain) is recalled
from upstream documentation and was not inspected here; read it as
`hypothesis:` until the package is built and searched.

## By subject

### Cayley-Dickson algebras, octonions, sedenions, hypercomplex numbers

`opam search` returns no Rocq package for `octonion`, `hypercomplex`,
`cayley` beyond geometric algebra, `nilpotent` or `zero divisor`. The
trees of gororoba-math are the formalization, in two shapes (read from the
file headers at gororoba-math 22f01f6):

- `rocq/open/theories/CayleyDicksonAlgebra.v` defines the doubling at
  dimensions 2 and 4 as records over Stdlib `R` (`CDComplex` with
  fields `cre`, `cim`), kept small for extraction, and mirrors a Rust
  kernel.
- `rocq/quantum/CdTowerRing.v` defines the whole tower as a recursive
  type `cd (k : nat)` inside a functor `RingTower` over a
  commutative-ring signature, with the product
  `(a, b)(c, d) = (ac - conj(d) b, da + b conj(c))`;
  `CdTowerDomain.v` states it over an ordered integral domain and proves
  that `a z = 0` exactly when `z a = 0` (Corollary 9.3 of Biss, Dugger
  and Isaksen).

A new result builds on those and keeps the product and sign convention
their headers fix.

Building blocks that exist:

- MathComp `ring`, `matrix`, `mxalgebra`, `vector`, `sesquilinear`:
  non-commutative rings (`nzRingType`), unit rings, integral domains
  (`idomainType`: no zero divisors), algebras (`algType`), finite
  dimensional vector spaces, bilinear and hermitian forms. hypothesis:
  MathComp's ring structures all assume associativity, so a product from
  the octonions on needs its own carrier, as the recursive pair type of
  `CdTowerRing.v` provides.
- `rocq-mathcomp-real-closed` 2.0.6 (builds): real closed fields
  and the complex numbers `R[i]` over one, the first doubling step.
- `coq-geometric-algebra` 0.8.12 (fails on 9.3: `Unable to locate
  library Min` in `Aux.v`, a Stdlib file removed since): "Grassman Cayley
  and Clifford formalisations". No Clifford-algebra package builds on
  9.3, so quaternions as an even Clifford algebra, and the nilpotent and
  zero-divisor elements of degenerate forms, are stated over MathComp
  matrices or the gororoba trees.
- `coq-robot` 0.1 (quaternions and dual quaternions for rigid motion):
  conflicts with this switch; it requires Coq below 8.14.

### Nilpotent elements, zero divisors, dual numbers

- Stdlib and MathComp state these directly: nilpotency as `x ^+ n = 0`,
  zero divisors as `x * y = 0` with both nonzero, and their absence as
  the `idomainType` axiom. `mathcomp/solvable/nilpotent.v` is about
  nilpotent groups, a different notion.
- Dual numbers `R[eps]/(eps^2)` and other truncated polynomial rings come
  from `mathcomp/algebra/qpoly.v` (polynomials modulo a polynomial) and
  `ring_quotient.v`.
- Matrix nilpotency and minimal polynomials: `mxpoly.v`, `mxred.v`,
  `spectral.v`.
- `coq-coqeal` 2.1.2 (builds): effective algebra with refinements
  (Smith normal form, Karatsuba, Strassen, rank), for computing over the
  structures above inside proofs.

### p-adic numbers and valuations

`opam search` returns no package for `padic` or `p-adic`. Available
pieces: `zmodp.v` (`'Z_p`, `'F_p`), `intdiv.v` and `ssrint.v` for
divisibility and valuations over integers, `rat.v`, and
`rocq-mathcomp-analysis` 1.19.0 (builds, 23 min at 8 jobs) for topology, normed
spaces and completions. A p-adic development in Rocq starts from those; in
Lean, Mathlib already has `Padic` and `PadicInt` (see the Lean skill's
library reference), so a p-adic statement is cheaper to formalize there.

### Real and complex analysis, intervals, floating point

| Package | Version | On Rocq 9.3.0 | Holds |
|---|---|---|---|
| coq-coquelicot | 3.4.5 | builds | real analysis over Stdlib `R`: limits, derivatives, integrals, series |
| coq-interval | 4.11.5 | builds | tactic proving bounds on real expressions by interval arithmetic |
| rocq-mathcomp-analysis | 1.19.0 | builds | classical analysis on MathComp structures: topology, measure, integration |
| coq-math-classes | 9.2.0 | builds | type-class algebraic hierarchy |
| coq-libvalidsdp | 1.1.2 | builds | "LibValidSDP" (its synopsis); hypothesis: floating-point positive-definiteness checks with error bounds |
| coq-corn | 9.2.0 | refused (`coq-core < 9.3`) | constructive reals |
| coq-gappa | 1.11.0 | fails at `./configure` (`Failed to compile a native OCaml library`) | floating-point and round-off goals through the Gappa prover |
| coq-flocq | 4.2.2 | installed | IEEE-754 formalization, already used by `rocq/open` |

### Polynomials, number theory, finite algebra

| Package | Version | On Rocq 9.3.0 | Holds |
|---|---|---|---|
| rocq-mathcomp-multinomials | 2.5.0 | builds | multivariate polynomials, monomial orders |
| rocq-mathcomp-finmap | 2.2.4 | builds | finite sets and maps, finitely supported functions |
| rocq-mathcomp-character | 2.6.0 | builds | group representations and characters |
| rocq-bignums | 9.0.0+rocq9.2 | builds | arbitrary-precision numbers that compute in the kernel |
| rocq-infotheo | 0.9.9 | builds | discrete probability, information theory |
| rocq-coqprime | 1.9.0 | refused (`rocq-core < 9.3.0`) | primality certificates |

### Linear algebra and quantum circuits

What gororoba-quantum's statements need (finite-dimensional complex
linear algebra, unitaries, tensor products, circuits) has one home that
builds on 9.3: MathComp. gororoba-math's `rocq/quantum` at 45e4729
imports Stdlib (`Lia`, `ZArith`, `Ring`, `PeanoNat`, `List`, `Bool`,
`Reals`, `Btauto`, `Zmod`) and its own modules and no MathComp, so
these rows describe what is available. The classes of
gororoba-quantum statements that lack a proof, with the library each
would use and the gaps no library covers, were surveyed on 2026-11-18; the rows below carry its result. `opam search` on
the index fetched 2026-11-17 finds, for `quantum`, `sqir`, `voqc`,
`coqq` and `qwire`, one Rocq package, `coq-quantumlib`, and the OCaml
packages `voqc` ("A verified optimizer for quantum circuits"), `qcaml`
and `openQASM`, which are programs and not proof libraries (not
installed in the measured switch); `tensor` and `zx` returned nothing on the index cached
2026-11-15. MathComp packages listed and not tested: `abel`,
`field-extra`, `cad`, `dioid`, `odd-order`, `word`, `classical`,
`reals`, `bigenough`.

| Package | Version | On Rocq 9.3.0 | Holds |
|---|---|---|---|
| rocq-mathcomp-algebra | 2.6.0 | installed | the files `matrix`, `mxalgebra`, `mxpoly`, `mxred`, `spectral`, `sesquilinear`, `vector`, `tensor`: matrices over a ring, rank, determinants, characteristic and minimal polynomials, hermitian forms |
| rocq-mathcomp-real-closed | 2.0.6 | builds | the complex numbers `R[i]` that amplitudes live in |
| rocq-mathcomp-analysis | 1.19.0 | builds | norms, limits and measure for continuous statements |
| coq-coqeal | 2.1.2 | builds | matrix algorithms that compute (rank, Smith normal form, Strassen) with refinement proofs |
| coq-quantumlib | 1.1.0 | fails: `The variable beq_nat_true_iff was not found` (`Prelim.v`); the same error in the first pass, on Rocq 9.1.1 as inferred from the order of that pass's logs | "Coq library for reasoning about quantum programs" (its synopsis); hypothesis: the matrix and complex-number base of SQIR and VOQC |
| rocq-laproof | 2.0.1 | refused (`coq-vcfloat` needs `coq-core < 9.3`); built in the first pass with CompCert 3.18, VST 2.17 and VCFloat 2.4.2, on Rocq 9.1.1 as inferred from the order of that pass's logs | accuracy and correctness proofs for floating-point linear-algebra programs |
| rocq-rouche-capelli | 0.2.0 | refused (`rocq-core < 9.1`) | the Rouché-Capelli theorem over MathComp |
| coq-matrix, coq-finmatrix | 1.0.6, 1.0.2 | fail: `Unable to locate library Stdlib.Bool.Sumbool` | "Formal matrix theory with multiple implementations"; "Matrix by fin" (their synopses) |
| coq-lin-alg | | refused (`coq < 8.10`) | linear algebra |

So a circuit identity over a fixed number of qubits is a statement about
MathComp matrices, proved by computation where the entries compute, and
a port of QuantumLib to 9.3 starts at the removed Stdlib lemma names. In
Lean, Mathlib v4.35.0 holds `Matrix.kroneckerMap`
(`Mathlib/LinearAlgebra/Matrix/Kronecker.lean`), `Matrix.unitaryGroup`
(`Mathlib/LinearAlgebra/UnitaryGroup.lean`), tensor products
(`Mathlib/LinearAlgebra/TensorProduct/Basic.lean`) and inner product
spaces (`Mathlib/Analysis/InnerProductSpace/Basic.lean`); the
declarations of those files and of the matrix exponential, positive
semidefinite matrices, the Hermitian spectral theorem and completely
positive maps between C*-algebras (`CompletelyPositiveMap`) elaborate
against Mathlib v4.35.0, and partial trace, Kraus and Choi forms are
absent (the survey section of the inventory above).

### Tactics and automation

| Package | Version | On Rocq 9.3.0 | Holds |
|---|---|---|---|
| rocq-mathcomp-zify | 1.7.0+2.4+9.0 | builds | `lia`/`nia` over MathComp numeric types |
| rocq-relation-algebra | 1.9.2 | builds | relation algebra, Kleene algebra with tests |
| coq-mathcomp-algebra-tactics | 1.2.7 | refused (`coq-core < 9.2`) | `ring`, `field`, `lra`, `nra`, `psatz` for MathComp structures |
| rocq-aac-tactics | 9.0.0 | refused (`rocq-core < 9.3`) | rewriting modulo associativity and commutativity |
| coq-itauto | 9.1.0 | refused (`coq < 9.1`) | reflexive SAT with theory leaves |
| coq-hammer | 1.3.3 | refused (`rocq-core < 9.3`) | external ATPs with proof reconstruction |
| coq-quickchick | 2.2.0 | refused (`coq-simple-io` needs `coq < 9.1`) | property-based testing of statements before proving them |

### Metaprogramming, import, tooling

| Package | Version | On Rocq 9.3.0 | Holds |
|---|---|---|---|
| rocq-stdpp | 1.13.0 | builds | extended standard library (maps, sets, `solve_proper`) |
| rocq-metarocq | 1.5.1 | no release for 9.3 (the released packages stop at Rocq 9.2: `opam install --dry-run rocq-metarocq` on a 9.3 switch plans 1.5.1+9.2 by downgrading `rocq-core`, `rocq-runtime` and `rocq-equations` to 9.2, measured 2026-12-09; its `9.3` branch builds from source without the extractable template library, see the extraction skill) | reified terms, verified erasure |
| rocq-lean-import | 0.0.2 | refused (`rocq-core < 9.3`) | imports Lean export files into Rocq |
| coq-dpdgraph | 1.0 | refused (`coq < 9.1`) | dependency graphs between constants |
| coq-lsp, vsrocq-language-server | 0.2.5+9.1, 2.5.0 | conflict with OCaml 5.5.1 (read 2026-11-15, not rebuilt) | language servers; this switch has neither |

## Choosing

- A statement about finite matrices, polynomials or finite groups: MathComp.
- A statement over Stdlib `R` with limits or integrals: Coquelicot;
  bounds on a closed real expression: Interval.
- A non-associative algebra: explicit product tables or bilinear maps over
  the gororoba trees; no library supplies the hierarchy.
- A matrix, unitary or circuit statement: MathComp `matrix` with
  `real-closed` complex numbers; no quantum library builds on 9.3.
- Any new package: install it in a copy of the switch under
  `opam switch set-invariant` first, since the qualified switch is
  recorded evidence (`rocq/open/opam/qualified-rocq-9.3.export` in
  gororoba-math), `ci/install_rocq.sh` pins it, and an unconstrained
  install can replace Rocq itself.
- A refused package is a release lagging 9.3, not a broken one: the
  15 that build took 24 s to 23 min each at 8 jobs.
