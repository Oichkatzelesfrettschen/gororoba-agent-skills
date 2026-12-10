# Rocq proof engineering

Each code block below is held by a file of `../examples/good` that
compiles under `-w +default` on Rocq 9.3.0 with rocq-stdlib 9.2.0
(measured 2026-11-15; `search.v`, `hints.v`, `automation.v`,
`ssr_ltac2.v`, `closed.v`, `syntax_9_3.v`, `sorts.v`, `advanced.v`,
`all_assumptions.v`).
[coverage.md](coverage.md) maps the manual's chapters to these files. A tactic or
command named only in prose or in a table is from the 9.3 manual
(https://rocq-prover.org/doc/v9.3/refman) unless marked measured.

## Search

```coq
From Stdlib Require Import Arith.
Search (_ + 0 = _).                       (* pattern anywhere in the statement *)
Search "comm" inside Nat.                 (* name fragment, restricted to a module *)
Search concl:(_ <= _) (_ + _) inside Nat. (* conclusion pattern and a second pattern *)
Search [ is:Lemma headconcl:le (_ * _) ]. (* kind, head of conclusion *)
About Nat.add_comm.                       (* implicit arguments, opacity, location *)
Locate "_ + _".                           (* what a notation means, per scope *)
Check Nat.add_comm.
Print Assumptions Nat.add_comm.
```

- Search items: a string matches a name fragment; a pattern uses `_` or
  `?x`; prefixes `head:`, `hyp:`, `concl:`, `headhyp:`, `headconcl:`
  place the pattern; `is:Lemma` and its siblings filter by kind; a leading
  `-` negates; `inside M` and `outside M` restrict modules (manual,
  "Search").
- `Set Fuzzy Search N.` (9.3) also returns names within edit distance
  N of the searched string (default 2, 0 for exact only; strings of
  length 4 or less always match exactly). Measured: with distance 1,
  `Search "add_comn" inside Nat.` returns `Nat.add_comm`.
- Only `Require`d libraries are searched, so import the candidate library
  in the query file.
- Naming differs by library: Stdlib `Nat.add_comm`, `Z.mul_le_mono_nonneg`;
  MathComp `addnC`, `mulrDl`, with suffix letters for the algebraic law
  (C commutativity, A associativity, D addition, K cancellation).

## Structure of a proof script

```coq
Set Default Goal Selector "!".   (* a tactic applies to exactly one focused goal *)
Lemma both : True /\ True.
Proof.
  split.
  - exact I.
  - exact I.
Qed.
```

- With the `"!"` selector an unfocused tactic on two goals is an error
  (`Expected a single focused goal but 2 goals are focused`), so a script
  breaks at the step that changed the goal count.
- Open every proof with `Proof.`; its absence warns
  `missing-proof-command`.
- In a section, `Proof using h1 h2.` fixes which section hypotheses the
  lemma depends on. `Set Suggest Proof Using.` prints the minimal
  annotation, and `Set Default Proof Using "Type".` sets a default
  (manual, "Proof using").
- `Fail CMD.` succeeds when CMD fails; `Succeed CMD.` runs CMD and
  discards its effect; `Timeout N CMD.` and the tactical `timeout N tac`
  bound seconds.
- Name what you introduce (`intros n IH`), since generated names change
  between versions; `rocq compile -mangle-names _x` proves the script free
  of them.
- `Set Generate Goal Names.` (9.2) names the goals of `induction`,
  `destruct` and `eapply` (`?O`, `?S` for `nat`) for use as selectors.

## Automation ladder

| Goal shape | Tactic | Import | Note |
|---|---|---|---|
| closed computation, definitional equality | `reflexivity`, `easy`, `now tac` | prelude | |
| linear arithmetic over nat, Z, N, positive | `lia` | `Stdlib.Lia` | complete; replaces `omega`, which no longer exists |
| nonlinear integer arithmetic | `nia` | `Stdlib.Lia` | incomplete heuristic |
| linear real or rational arithmetic | `lra` | `Stdlib.Lra` | `R` brings the Reals axioms |
| nonlinear real arithmetic | `nra` | `Stdlib.Lra` | incomplete |
| polynomial certificates | `psatz Z 1` (domain, then search depth) | `Stdlib.Psatz` | needs the external `csdp` binary; measured: without it the tactic fails naming CSDP |
| ring identities | `ring`, `ring_simplify` | `Stdlib.Ring` or the ring's module | needs a declared ring structure |
| field identities | `field`, `field_simplify` | `Stdlib.Field` | leaves the nonzero side conditions |
| equalities with uninterpreted functions | `congruence` | prelude | 9.2 extends it to primitive ints, floats and strings |
| propositional | `tauto`, `intuition`, `firstorder` | prelude | `intuition` runs `auto` on leaves |
| hint-driven search | `auto with DB`, `eauto with DB`, `typeclasses eauto with DB` | prelude | databases are explicit |
| decidable instance | `vm_compute; reflexivity` on a boolean decision | prelude | proof by reflection |

`zify` extends `lia` to more types. A failing `lia` on a true linear
goal usually means a term it treats as opaque: unfold the definition or
`pose proof` the needed fact first.

## Hints, opacity and unfolding

```coq
Create HintDb mydb.
#[local] Hint Resolve helper : mydb.        (* an undeclared database warns since 9.2 *)
#[global] Typeclasses Opaque Nat.mul.
Arguments Nat.mul : simpl never.            (* simpl and cbn leave it folded *)
Strategy 100 [Nat.pow].                     (* conversion unfolds it last *)
Opaque Nat.add. Transparent Nat.add.        (* tactic-level opacity; the kernel ignores it *)
```

- Give every `Hint` and `Instance` a locality attribute: `#[local]`,
  `#[export]` (active where the module is imported) or `#[global]`.
- `Qed` makes a constant opaque for good; `Defined` keeps it unfoldable.
  `abstract tac` proves a subgoal as a separate opaque lemma, which keeps
  the main term small.
- `Print Hint X.`, `Print HintDb mydb.` and `Set Typeclasses Debug.`
  explain a search.

## SSReflect and MathComp 2.6

```coq
From Corelib Require Import ssreflect.
Lemma sym (a b : nat) (h : a = b) : b = a. Proof. by rw h. Qed.
```

- 9.3 renames the SSReflect rewriting tactic to `rw`; with `ssreflect`
  imported, `rewrite` is still the SSReflect tactic and warns
  `rewrite-rw`, an error under `-w +default` (measured).
- MathComp 2.6.0 renames the aggregate files: `all_boot`, `all_order`,
  `all_algebra` warn as deprecated library files; write
  `From mathcomp Require Import boot order algebra.` (measured).
- Importing those aggregates overrides `nat_scope` notations
  (`notation-overridden`) and importing `ssralg` reports
  `ambiguous-paths`; both are errors under `-w +default` (measured).
  `rocq/open` of gororoba-math therefore writes
  `From mathcomp Require boot order algebra.` with no `Import`, then
  imports single modules (`Import matrix.`) and qualifies the rest.
- Structures since MathComp 2: `nzRingType`, `comNzRingType`,
  `fieldType`, built with Hierarchy Builder (`HB.mixin`, `HB.factory`,
  `HB.structure`, `HB.instance Definition`; `From HB Require Import
  structures.`).
- Idioms: `move=> x y h`, `case: x => [|n]`, `elim: n => [|n IH]`,
  `apply/eqP`, `rw !mulrDl -addrA`, `by []`, views with `/andP`, and
  boolean reflection (`reflect P b`) to move between `Prop` and `bool`.

## Ltac2

```coq
From Ltac2 Require Import Ltac2.
Ltac2 my_intro () := intros.
Goal forall n : nat, n = n. Proof. my_intro (); reflexivity. Qed.
Ltac2 Eval List.map (fun x => Int.add x 1) [1;2;3] |> List.length.
```

- Ltac2 is typed, with ML-style data and exceptions; `Ltac2 Eval` runs an
  expression. 9.3 adds the pipe notations `|>` and `@@`, and 9.2 adds
  `Ltac2 Custom Entry` for notations.
- Importing `Ltac2` makes it the default proof language of the file. Call
  an Ltac1 tactic as `ltac1:(lia)`, and Ltac2 from Ltac1 as `ltac2:(...)`.
- Keep `Ltac` for short macros over existing tactics; write anything with
  data structures, backtracking control or error handling in Ltac2.

## Equations

```coq
From Equations Require Import Equations.
Equations fact (n : nat) : nat :=
fact 0 := 1;
fact (S n) := S n * fact n.
Check fact_equation_2.   (* forall n, fact (S n) = S n * fact n *)
```

Equations 1.3.2 compiles definitions by dependent pattern matching, proves
the defining equations (`f_equation_N`), and derives a functional
elimination principle (`funelim (f x)`). Well-founded recursion is
written `by wf (measure x) lt`. A structural definition is closed under
the global context (measured).

## Terms and syntax new in 9.x (measured)

```coq
Definition is_zero (n : nat) : bool := if n is O then true else false. (* 9.3 *)
Record pt := { px : nat; py : nat }.
Definition p0 := {| px := 1; py := 2 |}.
Definition p1 := {| p0 with py := 5 |}.                               (* 9.3 *)
Variant t3 (a b : Type) := C1 of a & b | C2 x of x = 0.               (* 9.3 *)
Definition anon & nat & bool := 0.                                    (* 9.3 *)
```

`of` is a reserved keyword from 9.3 on, so an identifier of that name
needs renaming.

## Universes, sorts, records

- `#[universes(polymorphic)] Definition pid@{u} (A : Type@{u}) (a : A) := a.`
  makes one definition polymorphic. `Set Universe Polymorphism.` changes
  every later definition of the file, so prefer the attribute.
- Sort-polymorphic instances are written `@{s ; u}` since 9.1 (`@{s | u}`
  before).
- `SProp` is the sort of definitionally irrelevant propositions: with
  `Inductive sUnit : SProp := stt.`, any `x : P a` converts to `P b`
  (measured). A term of `SProp` type is not a term of a `Type` universe;
  box it in a record to use it there.
- `Set Primitive Projections.` gives records definitional eta. From 9.2 a
  record in `Type` or `Prop` whose fields are all in `SProp` gets
  primitive projections without eta.
- `Set Printing Universes.`, `Print Universes.` and
  `Set Printing Fully Qualified.` (9.2) expose what an error message
  abbreviates.
- Nested inductives get induction hypotheses for nested arguments from 9.2
  once an `All` predicate is registered; `Scheme All` generates it.

## Modules, classes, rewriting, coercions, primitives

Each construct below is compiled in `../examples/good/advanced.v`.

- **Signatures and functors.** `Module Type RING. Parameter t : Type. ...
  Axiom add_zero : ... End RING.` declares a signature;
  `Module Double (R : RING). ... End Double.` is a functor over it;
  `Module ZRing <: RING.` checks an implementation against the signature
  and keeps its definitions transparent (`:` would seal them);
  `Module ZPairs := Double ZRing.` instantiates. An `Axiom` inside a
  `Module Type` is a field to be implemented, so
  `Print Assumptions ZPairs.add_zero` is closed (measured). This is the
  shape of `RingTower` in `rocq/quantum` and of `QuatOps` over
  `FLOAT_OPS` in `rocq/open`; a functor applied to a module whose
  fields are themselves `Axiom`s does carry them.
- **Type classes.** `Class Monoid (A : Type) := { unit : A; ... }.`,
  `#[export] Instance nat_monoid : Monoid nat := {| ... |}.`, and
  `\`{Monoid A}` to generalize over an instance. Resolution is proof
  search over the `typeclass_instances` database, so `Hint Mode`,
  instance priorities and `Typeclasses Opaque` bound it.
- **Generalized rewriting.** Declare the relation an `Equivalence` and
  each function a morphism,
  `#[export] Instance f_proper : Proper (R ==> R) f.`; then `rewrite h`
  with `h : R a b` works under `f` (`From Stdlib Require Import Setoid
  Morphisms.`). A missing `Proper` instance is the usual cause of a
  failed setoid rewrite.
- **Coercions.** `Record pos := { val :> nat; ... }.` lets a `pos` stand
  where a `nat` is expected; `Set Printing Coercions.` shows them.
- **Canonical structures.** `Structure eqType := { sort :> Type; eqb :
  ... }.` with `Canonical nat_eqType := ...` lets unification find the
  structure from the carrier `nat`; MathComp is built this way through
  Hierarchy Builder.
- **Primitive numbers.** `From Corelib Require Import PrimInt63
  PrimFloat.` gives 63-bit integers (`5%uint63`) and binary64 floats
  (`3%float`) that the kernel computes natively; `reflexivity` proves
  `PrimFloat.add 1%float 2%float = 3%float` (measured). A claim that
  relates floats to real numbers goes through Flocq.
- **Coinduction.** `CoInductive`, `CoFixpoint` with guarded corecursion;
  a `match` forces one unfolding.

## Reading an error

| Message | Usual cause | First step |
|---|---|---|
| `Unable to unify "A" with "B"` | differing implicit arguments, coercions or scopes | `Set Printing All.` for that command |
| `Cannot find a physical path bound to logical path` | missing `-Q`/`-R`, wrong root, library not installed | `Print LoadPath.`; check the project file |
| `Compiled library X makes inconsistent assumptions over library Y` | stale `.vo` from another build | rebuild the dependents; keep one build tree |
| `Universe inconsistency` | a definition used at its own level | `Set Printing Universes.`; make the one definition polymorphic |
| `Non strictly positive occurrence` | the inductive appears left of an arrow in its own constructor | restructure; a container needs a strictly positive encoding |
| `Cannot guess decreasing argument of fix` / ill-formed recursive definition | recursion is not structural | `Equations ... by wf`, or fuel |
| `The LHS of X does not match any subterm of the goal` | the rewrite pattern is absent as written | `Check X.`; reshape the goal with associativity or commutativity first |
| `Expected a single focused goal` | goal selector `"!"` with several goals | add bullets |
| `Anomaly` | a bug in Rocq or a plugin | minimize and report; change approach |
