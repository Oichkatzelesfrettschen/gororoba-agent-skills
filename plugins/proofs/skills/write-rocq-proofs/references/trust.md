# What a Rocq verdict rests on

Measured on Rocq 9.3.0 on 2026-11-15 unless a row cites the manual
(https://rocq-prover.org/doc/v9.3/refman). The example files are under
`../examples`, and `../scripts/check-examples.sh` replays every row marked
"example".

## The three reports

**`Print Assumptions NAME.`** walks the dependencies of one constant.
Its outputs, verbatim:

| Situation | Output |
|---|---|
| nothing assumed | `Closed under the global context` |
| an `Axiom`, `Parameter` or `Conjecture` | `Axioms:` then `name : type` |
| a proof ended by `Admitted` | `Axioms:` then the lemma's own name and statement |
| `#[bypass_check(guard)]` fixpoint | `loop is assumed to be guarded.` |
| `#[bypass_check(positivity)]` inductive | `Bad is assumed to be positive.` |
| defined while `Unset Universe Checking` | `bad relies on an unsafe hierarchy.` |
| compiled with `-type-in-type` | the same line, then `Theory:` `Type hierarchy is collapsed (logic is inconsistent)` |
| `Set Printing All Assumptions.` and compiled with `-impredicative-set` | `Theory:` `Set is impredicative`, even for a lemma that uses none of it |
| the same flag and compiled with `-allow-rewrite-rules` | `Theory:` `Rewrite rules are allowed (subject reduction might be broken)` |

`Printing All Assumptions` is new in 9.3: it makes `Print Assumptions`
report theory assumptions (impredicative `Set`, rewrite rules, disabled
universe checking, indices not mattering) by the typing flags each
dependency was checked with, as well as the current settings (manual,
`Print Assumptions`). Without it a closed report says nothing about
them, so the verdict rule runs the report a second time with it on.
The flag also changes what an ordinary theorem prints (measured):
`Lemma one_one : 1 = 1` and a `lia` lemma each print
`Axioms:` then `eq relies on indices not mattering.`, with no
`Theory:` line, where the plain report prints
`Closed under the global context`. That entry is the same fact
`rocq check -o` lists for `Corelib.Init.Logic.eq` in every
development, so the second report is read for `Theory:` lines and for
entries other than that one.

**`rocq check -silent -o -Q DIR LOGICAL MODULE...`** loads the compiled
objects in a separate checker and prints a context summary with these
sections: `Theory: Set is predicative` (or impredicative),
`Theory: Rewrite rules are not allowed`, `Axioms`,
`Constants/Inductives relying on type-in-type`,
`Constants/Inductives relying on unsafe (co)fixpoints`,
`Inductives whose positivity is assumed`, and
`Inductives relying on indices not mattering` (which lists
`Corelib.Init.Logic.eq` and `eq_true` for every development). The summary
covers every module loaded, so one run audits a dependency closure.

**The compile itself**: exit status 0 from `rocq compile` without `-vos`,
with the project's warning set.

## Trust table

| Mechanism | What it does | Seen by Print Assumptions | Seen by `rocq check -o` | Evidence |
|---|---|---|---|---|
| `Admitted.` | records the statement as an axiom | yes, by name | yes, under Axioms | example `bad/trust_holes.v` |
| `admit.` then `Qed.` | rejected; `admit` needs `Admitted` | n/a | n/a | example `bad/admit_qed.v` |
| `Abort.` | discards the proof; no constant exists | `Fail Check name` succeeds | absent | measured |
| `Axiom`, `Parameter`, `Conjecture` | assumes a term | yes | yes | example |
| `Hypothesis`, `Variable` or `Context` outside a section | would act as a local `Axiom` or `Parameter`; 9.3 rejects each by default (`declaration-outside-section`, `context-outside-section`) | n/a | n/a | measured: exit 1 with no `-w` option; with the warning silenced the axiom shows in `Print Assumptions` |
| `Unset Guard Checking`, `#[bypass_check(guard)]` | accepts non-terminating fixpoints | yes | yes | example |
| `Unset Positivity Checking`, `#[bypass_check(positivity)]` | accepts non-positive inductives | yes | yes | example |
| `Unset Universe Checking`, `#[bypass_check(universes)]`, `-type-in-type` | collapses the universe hierarchy | yes | yes | example |
| `-impredicative-set` | changes the theory; the manual warns it is inconsistent with the functional axiom of choice and the principle of description | a `Theory:` line under `Set Printing All Assumptions` only | the checker run without the flag rejects a module that uses it (`Fatal Error: Type error`, exit 129) and accepts one that does not; `Theory: Set is impredicative` prints only when the checker gets the flag too | measured |
| `-allow-rewrite-rules`, `Symbol`, `Rewrite Rule` | adds user conversion rules with no confluence or termination check; two type-preserving rules that are not confluent prove `False` with no warning under `-w +all` | the symbol under `Axioms:` with its type, no rule, and `Theory: Rewrite rules are allowed (subject reduction might be broken)` without `Printing All Assumptions` | accepts the module; `Theory: Rewrite rules are allowed (consistency, subject reduction, confluence and normalization might be broken)` and the symbol under `Axioms` | example `bad/rewrite_rules.v`; manual, "User-defined rewrite rules". An allow-list of axiom names cannot admit a symbol: its rules are in no report, so the verdict requires the line `Rewrite rules are not allowed`; a source that fails without the flag stops at `Symbol declaration requires passing the flag` |
| `-vos` | skips every opaque proof body | not run at all | no `.vo` to check | example `bad/false_qed.v`: exit 0 on a false `Qed` proof |
| `-vok` | checks proofs against `.vos` interfaces, writes an empty `.vok` | n/a | no `.vo` to check | measured: exits 1 on the same file |
| `rocq check -admit M`, `-norec M` | loads M, or its dependencies, unchecked | n/a | those modules are outside the verdict | help |
| `vm_compute`, `vm_cast_no_check` | kernel accepts the conversion through the bytecode machine | no | re-checked; the checker's `-bytecode-compiler` defaults to `no`, so it uses the standard conversion and takes 6 to 7 times the compile on two `vm_compute`-heavy modules ([performance.md](performance.md)) | help; measured 2026-11-18 |
| `native_compute` | conversion through compiled OCaml | no | as above | disabled in this build |
| `Declare ML Module`, plugins | run OCaml inside Rocq | no | the checker never loads plugins, so the `.vo` check stands apart from them | manual |
| `Extraction`, `Extract Constant`, `Extract Inductive` | print target code outside the kernel's guarantee; a directive replaces a term's code with any string | no: `two := 2` is closed and extracts as `666` after `Extract Constant two => "666"` | no | measured (skill `extract-verified-rocq-code`) |

Two consequences shape a gate. First, each measured row of this table but
`-vos`, `-admit` and `-norec` leaves a trace in one of the two reports
or fails the checker, so the pair audits a full build for the mechanisms
listed here; a mechanism outside the table has no such evidence. Second,
the `Theory` lines describe the options the checker itself was given, and
the three exceptions are properties of how the build and the check were
invoked, so the gate fixes its own argument vectors, keeps
`-impredicative-set` and `-admit` out of them, and records them.

## Axioms that the standard library brings (measured, rocq-stdlib 9.2.0)

| Import and use | `Print Assumptions` shows |
|---|---|
| `Classical`, `classic` | `classic : forall P : Prop, P \/ ~ P` |
| `FunctionalExtensionality`, `functional_extensionality` | `functional_extensionality_dep` |
| `Reals`, any lemma over `R` (here `Rplus_0_r`) | `ClassicalDedekindReals.sig_forall_dec` and `functional_extensionality_dep` |
| `Program.Equality`, `dependent destruction` | `Eqdep.Eq_rect_eq.eq_rect_eq` |
| `lia`, `nia`, `ring`, `congruence` over nat and Z | none |
| `Equations` definition by structural recursion | none (`Closed under the global context`) |

A project that claims an axiom-free result keeps the list empty. A project
over `R` records the two Reals axioms as its accepted base. Which axioms
are acceptable is a decision recorded per project; a skill's built-in
allow-list is a policy presented as a fact.

## Statement fidelity

The kernel checks the proof of the statement as written. The reading of
the statement is the author's work:

- `Check` the theorem and read every implicit argument (`About`,
  `Set Printing All` for one command).
- `Locate "notation"` for each notation, and `Print` each definition the
  statement mentions, down to the library.
- Evaluate one concrete instance with `Compute` or `Eval vm_compute in`.
- Write `Fail` in front of a deliberately false variant; a variant that
  the same proof script proves reveals a vacuous hypothesis.
- Compare the binder types with the informal claim: `nat` against `Z`,
  `<` against `<=`, a section variable generalized at `End`.

## Extraction and axioms

An axiom in `Prop` is erased by extraction. An axiom whose type is
informative (for example `constructive_indefinite_description`,
`epsilon` or a `Parameter n : nat`) has no realizer: built-in extraction
still exits 0 and emits `failwith "AXIOM TO BE REALIZED"` with the
warning `extraction-axiom-to-realize`, an error under `-w +default`
(measured). `Print Assumptions` on the extracted root lists both kinds;
directives that replace code are invisible to it. The skill
`extract-verified-rocq-code` holds the full audit.
