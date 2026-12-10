# Rocq extraction pipelines and their switches

Measured on Rocq 9.3.0 where marked; the repository facts are read from
`rocq/open/Makefile` and `rocq/open/extraction/` of gororoba-math at
44a1b9b. The proof status and trusted parts of each route are in
[trust-bases.md](trust-bases.md); this file holds the mechanics. Manual: https://rocq-prover.org/doc/v9.3/refman, "Program
extraction".

## The built-in extractor

```coq
From Stdlib Require Extraction.
From Stdlib Require Import ExtrOcamlBasic.
Extraction Language OCaml.
Recursive Extraction sum_to.     (* prints the code and its dependencies *)
Print Assumptions sum_to.        (* the audit of what the code rests on *)
```

This compiles under `-w +default` (`../examples/builtin/extraction.v`) and
prints OCaml for `nat`, `add` and the function. `Extraction "file.ml"
name.` writes a file; `Set Extraction Output Directory "dir".` chooses
where. Targets are OCaml, Haskell and Scheme.

The extractor is OCaml code outside the kernel, so its output is trusted,
not checked: the proofs hold of the Gallina term, and the printed program
is believed to behave the same.

## What moves the trust boundary

| Construct | Effect on the extracted code |
|---|---|
| `Extract Constant c => "ocaml code".`, `Extract Inductive` | replaces a term by unverified target code; each one is an assumption |
| `ExtrOcamlBasic`, `ExtrOcamlNatInt`, `ExtrOcamlZInt` | map types to native ones; the `int` maps overflow where `nat` and `Z` do not |
| an axiom in `Prop` | erased; the program runs |
| an axiom with data (`epsilon`, `constructive_indefinite_description`, a `Parameter` of a type) | extraction still exits 0 and emits `failwith "AXIOM TO BE REALIZED (...)"` with the warning `extraction-axiom-to-realize`, which `-w +extraction-axiom-to-realize` or `-w +default` makes an error (measured, `../examples/builtin/axiom_realize.v`) |
| a module functor over a signature | extracts as an OCaml functor; the implementation supplied at link time is unverified |
| `Qed` on a term used for computation | opaque to reduction inside Rocq; extraction still reads the body |

`Print Assumptions` on the extraction root lists the logical axioms and
parameters reachable from it. It does not see extraction directives.
Measured:

```coq
Definition two : nat := 2.
Print Assumptions two.            (* Closed under the global context *)
Extract Constant two => "666".
Recursive Extraction two.         (* let two = 666 *)
```

So an extraction audit is the five-part verdict rule of the skill: a
specification theorem, the assumption report, the replacement inventory
of [replacements.md](replacements.md), the route's trusted base, and the
pinned final artifact.

## In rocq/open of gororoba-math

- `make extract` compiles `extraction/ExtractQuaternion.v`, which
  extracts the functor `QuatOps` over the signature `FLOAT_OPS` to
  `extraction/extracted_quat.ml`. Its header states the boundary: the
  mapping from the `FLOAT_OPS` axioms to OCaml floats is unverified, and
  the functor is extracted rather than its instance at `R`, which would
  pull in the construction of the reals.
- `make extract-check` compares the output with
  `extraction/golden/extracted_quat.ml.golden`; the admission gate runs
  it. A change to an extracted definition changes the golden file in the
  same commit. The `extract` recipe passes no warning option; the gate's own compile of
  `extraction/ExtractQuaternion.v` runs under `-w all,+default` (gororoba-math `AGENTS.md`).
- `make extract-c` and `make extract-r2vb-c` emit C through CertiRocq
  (`From CertiRocq.Plugin Require Import CertiRocq.`,
  `CertiRocq Compile name.`) with no option, so through the default
  direct C back end (`Codegen/LambdaANF_to_Clight_stack.v`), for which
  the package holds no correctness theorem. They run under
  a separate opam switch (`rocq-certirocq`: rocq-certirocq 0.9.1+9.1 on
  rocq-core 9.1.1, OCaml 4.14.2, measured from `opam list`), not under the
  9.3 switch. Each removes its outputs first and compiles the theories it
  reads under the running switch, so no file or object of an earlier
  build stands in (gororoba-math pull request 52, merged 0472522).
  `extract-r2vb-check` compares the emitted `.c` and `.h`, the glue `.c`
  and `.h` (`golden/r2vb_dp4_extraction.sha256`) and the 21 runtime `.c`
  and `.h` files (`golden/certirocq_runtime.sha256`), and writes the
  prebuilt runtime objects' digests, the gcc version and the switch
  packages to `extraction/r2vb_dp4_record.txt` without comparing them.
  `extract-c-check` compares the `sint_range_admit` `.c` and `.h` with
  `golden/fp24_admit_extraction.sha256` and compiles the `.c` with
  warnings as errors. `test-r2vb-correspondence` compiles each unit with
  `gcc -O1 -std=gnu11 -Werror`: the hand-written harnesses under `-Wall
  -Wextra`, the emitted units with only `-Wno-int-conversion`, the glue
  also with `-Wno-format -Wno-format-security`, and `gc_stack.c` from the
  pinned runtime source; it records the binaries' digests in
  `extraction/r2vb_dp4_test_record.txt` and runs the emitted code against
  a native reference on known-good and known-bad rows. By the skill's
  rule 5 the prebuilt runtime objects, gcc and the final binaries are
  recorded rather than pinned.
- `extraction/RustExtractSpike.v` records an evaluation of
  rocq-rust-extraction 0.2.0 and its deferral (records become enums;
  module types have no trait mapping); the Rust in use is a manual
  translation.

## Extraction pipelines: packages and switches (measured 2026-11-15)

Names and versions from the cached opam index; each row marked "runs" was
exercised on a two-line function `double` in the switch named.

| Pipeline | Package today | Older name | Switch | State |
|---|---|---|---|---|
| Gallina to C or Wasm, partially verified compiler ([trust-bases.md](trust-bases.md)) | `rocq-certirocq` 0.9.1+9.1 (with `coq-compcert` 3.18, `coq-wasm` 2.2.0, MetaRocq 1.5.1+9.1) | `coq-certicoq`, last 0.9+8.19 | `rocq-certirocq`: Rocq 9.1.1, OCaml 4.14.2 | ran on 2026-11-15 (one run, not retained): `CertiRocq Compile double.` wrote `Tiny.double.c` and `.h` in 0.7 s; `Print Assumptions double` closed |
| Verified erasure to Malfunction, then OCaml | `rocq-verified-extraction` 1.0.0+9.1 (with `malfunction` 0.7.1, MetaRocq 1.5.1+9.1) | `coq-verified-extraction`, last 0.9.2+8.19 | `rocq-verified-ext`: Rocq 9.1.1, OCaml 5.3.0 | ran on 2026-11-15 (one run, not retained): `Verified Extraction double.` printed a Malfunction module in 2.6 s |
| The same, older | `rocq-verified-extraction` 0.9.3+9.0, MetaRocq 1.4+9.0 | | an older switch: Rocq 9.0.0 | installed; not exercised |
| Reified terms and verified erasure | `rocq-metarocq` 1.5.1+9.2 is the newest | `coq-metacoq`, last 1.3.4+9.0 | inside the two switches above at 1.5.1+9.1 | not installable on Rocq 9.3: on a 9.3 switch opam plans 1.5.1+9.2 only by downgrading `rocq-core` to 9.2 (6 downgrades, 13 recompiles; dry run, 2026-12-09); [libraries.md](../../write-rocq-proofs/references/libraries.md) |
| Gallina to Rust | `rocq-rust-extraction` 0.2.1; `rocq-typed-extraction` 0.2.1 | `coq-rust-extraction` 0.1.1 | none | not installed; `RustExtractSpike.v` evaluated 0.2.0 and deferred it |
| Smart-contract extraction | `rocq-concert` 1.0.1 | | none | not installed |

### Rocq 9.3 (measured 2026-11-16)

A switch of Rocq 9.3.0 built from development branches stopped short of
CertiRocq:

- MetaRocq's `9.3` branch compiles on 9.3.0 (35 min at 3 jobs), but it
  provides no `rocq-metarocq-template.extractable` library.
- CertiRocq `rocq-master` links that library and tracks Rocq master and
  MetaRocq `main`; MetaRocq `main` fails on 9.3.0
  (`src/template-src/tm_util.ml:293` expects the Rocq master type
  `UVars.AbstractContext.t`, and its generated
  `src/template-extractable/caml_byte.ml` uses master's `Rocq_x00`
  naming). CertiRocq `rocq-master` also ships `Rocq_`-prefixed
  extracted code (`plugins/cplugin/static/camlrocq.ml`).
- CompCert master compiles on 9.3.0 with `./configure
  -ignore-coq-version -use-external-Flocq`; its bundled Flocq clashes with
  `coq-flocq` for WasmCert-Coq ("makes inconsistent assumptions over
  library Flocq.IEEE754.Binary"). WasmCert-Coq `rocq-master` then builds.
- `coq-menhirlib` 20260209 fails on 9.3.0 (`Interpreter.v:194`,
  "Proof" must be the first command); CompCert master's bundled copy moves
  those `Proof` lines and compiles.

So no CertiRocq for 9.3.0 exists without porting MetaRocq and CertiRocq;
CertiRocq and verified extraction therefore stay on
their Rocq 9.1 switches and everything else on 9.3.

Consequences:

- No verified pipeline in the index targets Rocq 9.3. A source that is
  extracted through one must also compile on Rocq 9.1.1, so it keeps to
  the language both versions share: no `rw`, no `{| t with ... |}`, no
  `if ... is`, no `& T` binders ([versions.md](../../write-rocq-proofs/references/versions.md)).
- The command is `CertiRocq Compile NAME.` with
  `From CertiRocq.Plugin Require Import CertiRocq.`; the spelling
  `CertiCoq Compile` and the package `coq-certicoq` belong to Coq 8.19
  and earlier.
- Each switch is its own trusted toolchain. A result states which switch
  produced it, as the gororoba-math Makefile does for its `extract-c`
  targets.
- Speed and size figures for extracted code that circulate in tutorials
  (per-target milliseconds for a hash function, for example) were not
  reproduced here and stay out of this skill.

## Choosing a route

| Need | Route | Trusts |
|---|---|---|
| OCaml to link or to translate by hand | built-in `Extraction` | the extractor, the OCaml compiler, every `Extract` directive |
| C from first-order Gallina | CertiRocq, as the repo does | the unproved passes of CertiRocq (no C back-end correctness theorem in the package), its runtime and glue, the C compiler; the switch is 9.1, so the source must compile there too |
| Wasm | `CertiRocq Compile Wasm` | the passes before the Wasm back end and the 62 axioms of `LambdaANF_Wasm_related` ([trust-bases.md](trust-bases.md)); `Compile Wasm` itself not run here |
| OCaml with a pipeline theorem | verified extraction | its declared axioms and unverified options, Malfunction and OCaml |
| a decision run inside the proof | `vm_compute` on a boolean function | Rocq's kernel with its bytecode machine; `rocq check` at its default re-checks with the checker's own reduction |

A numeric claim about extracted code (speed, size) needs its own
measurement on the target; none was taken here.
