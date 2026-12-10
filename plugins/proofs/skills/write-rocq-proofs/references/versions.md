# Rocq 9.0 to 9.3: what changed for a proof author

Source: `doc/sphinx/changes.rst` of rocq-prover/rocq at tag V9.3.0, the
"Summary of changes" of each version, and measurements on 9.3.0 where
marked. Releases of rocq-prover/rocq: 9.0.0 on 2025-03-12, 9.1.1 on
2026-02-09, 9.2.0 on 2026-03-27, 9.3.0 on 2026-09-19 (GitHub release
dates). rocq-prover/stdlib has its own line: 9.0.0 (2025-03-13), 9.1.0
(2026-02-10), 9.2.0 (2026-07-24); Rocq 9.3.0 runs with stdlib 9.2.0. The full lists are the "Changes in 9.N.0" sections; entries
marked **Changed** are the ones that can break a file.

## 9.3

- dune 3.21 or later for the `rocq.theory` stanza.
- Rocq packages: a findlib-backed install layout, the option
  `-package DEP` that adds the `-Q` options of DEP and its dependencies,
  and `rocq makefile --rocq-package`. The old `user-contrib` layout stays.
- Record update `{| t with n := v |}`.
- `if g is c then t else e` for `match g with c => t | _ => e end`.
- Anonymous binders `& T`, and `of T & ... & T` in constructors; `of`
  becomes a reserved keyword.
- The SSReflect tactic `rewrite` is renamed `rw`; the old name warns
  `rewrite-rw` (measured).
- `AllocLimit` and `alloc_limit` bound allocation in machine words
  (`AllocLimit 100 Mw CMD.`); they need Rocq built with memprof-limits
  (measured: ignored with a warning otherwise).
- `Set Fuzzy Search N.` for approximate `Search`.
- `Set Printing All Assumptions.` makes `Print Assumptions` report
  theory assumptions by each dependency's typing flags (#22164).
- `native_compute` restored under OCaml 5 on ARM64 (#22447).
- Ltac2 notations `@@` and `|>`.
- Eliminator generation handles nesting with primitive arrays.
- An Alectryon Markdown backend for `rocq doc`.
- Section variables and goal hypotheses of one name are no longer
  confused, which fixes clearing of section variables.

## 9.2

- `native_compute` returns under OCaml 5 on some x86 setups.
- Records in `Type` and `Prop` with only `SProp` fields get primitive
  projections without eta.
- Elimination constraints are elaborated implicitly and can be written
  (`Constraint s1 -> s2.`).
- Induction hypotheses for nested arguments once an `All` predicate is
  registered; `Scheme All` generates it.
- `induction` and friends find eliminators through `Register Scheme`
  rather than by name; the attribute `schemes` controls automatic schemes.
- `Set Generate Goal Names.` for `induction`, `destruct`, `eapply`.
- `congruence` handles primitive ints, floats and strings.
- `Ltac2 Custom Entry` and many Ltac2 additions.
- `Set Printing Fully Qualified.`
- Declaring a hint database implicitly is deprecated
  (`implicit-create-hint-db`, measured): write `Create HintDb` first.

## 9.1

- Guard-checker fixes for inconsistencies: a fixpoint accepted by an
  older version can be rejected now, and that rejection is the fix.
- Sort-polymorphic instances are written `@{s ; u}`.
- Ltac2 notation variables inside `Notation` are handled correctly.
- The attribute `refine` on `Definition`.
- Rocq can be configured relocatable.
- Extraction handles sort-polymorphic definitions.

## 9.0

- The project is the Rocq Prover; one `rocq` binary dispatches the tools.
- The standard library splits into `Corelib` (package `rocq-core`) and
  `Stdlib` (package `rocq-stdlib`, its own repository).
- The legacy loading mode for plugins is removed.
- Compatibility shims keep `coqc`, `coq_makefile`, `coqchk`, `coqdep`,
  `coqdoc`, `coqtop` and the others working, through the opam packages
  `coq-core`, `coq-stdlib` and `coq`.

## Porting a Coq 8.x file (each step measured on 9.3.0)

1. `From Coq Require Import X.` and `Require Import Coq.X.Y.` become
   `From Stdlib Require Import X.` (`deprecated-from-Coq`).
2. A bare `Require Import Lia.` gains its root: `From Stdlib Require
   Import Lia.` (`deprecated-missing-stdlib`).
3. `omega` is gone; use `lia`.
4. With `ssreflect` loaded, `rewrite` becomes `rw`.
5. MathComp: `all_ssreflect` is deprecated since 2.5.0 in favor of
   `boot` and `order`; 2.6.0 renames `all_boot`, `all_order` and
   `all_algebra` to `boot`, `order` and `algebra`.
6. `coq_makefile -f _CoqProject` becomes `rocq makefile -f _RocqProject`;
   dune projects move from `(using coq 0.8)` and `coq.theory` to
   `(using rocq 0.11)` and `rocq.theory`.
7. Compile with `-w +default` and fix what it reports; keep each
   deprecation fix in its own commit, apart from proof changes.

A file that must compile on both 8.20 and 9.x keeps `From Coq` and
accepts the warning for that tree alone, named in its project file.
