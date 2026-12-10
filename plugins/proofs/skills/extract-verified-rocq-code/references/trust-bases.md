# What each extraction route rests on

Read on 2026-11-16 from the installed switches, the packages' tagged
sources (CertiRocq `v0.9.1+9.1`, rocq-verified-extraction `v1.0.0-9.1`)
and gororoba-math at 44a1b9b. Two adversarial reviews (codex, agy) found
the CertiRocq and verified-extraction rows of the first version
overstated. Every line below was opened here except where a row says
"per reviewer, not opened".

## CertiRocq 0.9.1+9.1

- Its README: "Large parts of the CertiRocq compiler have been verified
  whereas others are in the process of being verified."
- `Compiler/pipeline.v` declares `Axiom print_Clight`,
  `print_Clight_names_dest_imports` and `print` ("realized in ocaml") and
  holds no end-to-end correctness theorem.
- Neither C back end comes with a correctness theorem in the package:
  the installed `Codegen/` holds the translations
  (`LambdaANF_to_Clight_stack.v`, the default; `LambdaANF_to_Clight.v`,
  used with `-cps`) and no `*_correct` file. Per reviewer, not opened:
  the upstream `theories/Codegen/LambdaANF_to_Clight_correct.v` ends in
  `Admitted` and is outside the project file.
- Both translations admit one proof obligation themselves: the validity
  obligation of `Program Definition to_float`, the conversion of
  primitive floats (`LambdaANF_to_Clight_stack.v:848-854`,
  `LambdaANF_to_Clight.v:765-773`). It bears on code that uses
  `PrimFloat`.
- Earlier passes also hold `Admitted`: installed
  `LambdaBoxMut/{term,stripEvalCommute,wcbvEval}.v`,
  `LambdaBoxLocal/expression.v`,
  `LambdaANF/LambdaBoxLocal_to_LambdaANF_correct.v`,
  `Libraries/HashMap.v` (found by `grep -l Admitted`; the lemmas were
  not each read).
- The Wasm back end has `Theorem LambdaANF_Wasm_related`
  (`CodegenWasm/toplevel_theorem.v`), which relates the LambdaANF
  program to the generated Wasm module. Measured 2026-11-16 on a 32-thread
  x86-64 laptop (`rocq-certirocq` switch, 8 s): `Print Assumptions` on it
  lists 62 axioms and no admitted lemma of CertiRocq: the `PrimInt63`
  operations with their `Uint63Axioms` specifications, the types
  `PrimFloat.float` and `PrimString.string`, `Classical_Prop.classic`,
  `functional_extensionality_dep`, `ClassicalDedekindReals.sig_forall_dec`
  and `sig_not_dec`, and five SIMD operations that WasmCert-Coq declares as
  axioms (`simd_execute.SIMD_ops.app_v{unop,binop,ternop,shiftop,testop}_str`).
  It covers that one step only; the passes before LambdaANF keep the
  admitted lemmas listed above.
- Trusted besides: the C runtime (`Plugin/runtime`: `gc_stack.c`,
  `prim_int63.c`, `prim_floats.c`, `certirocq_gmp.c`), generated glue,
  FFI declarations, GMP when `Plugin/GMP.v` is loaded (it declares
  axioms and registers them to GMP's C functions, `CertiRocq Register` at
  line 65), the C compiler
  and linker (gcc, or CompCert 3.18 from the switch), and the plugin
  itself, which is OCaml produced by Rocq's unverified built-in
  `Extraction` (`CertiRocq/extraction/extraction.v`).

## MetaRocq verified extraction 1.0.0+9.1

- Upstream proves `verified_malfunction_pipeline_theorem`
  (`theories/PipelineCorrect.v:568`) for erasure and compilation to
  Malfunction.
- It declares axioms: `assume_can_be_extracted` and `trust_coq_kernel`
  (`theories/Pipeline.v:187,529`), `unsupported_strings`,
  `unsupported_arrays`, `unsupported_lazy`, `unsupported_force`
  (`theories/CompileCorrect.v:428-439`), `Parameter Normalisation`
  (`theories/Firstorder.v:404`); `theories/Interpreter.v:811` is
  `Admitted`. Which of them the pipeline theorem depends on was not
  checked (`Print Assumptions verified_malfunction_pipeline_theorem`).
- Terms with constructors outside the verified fragment pass with an
  informational message "Warning: term contains constructors for which
  extraction is not verified" (or "environment contains ..."), and an
  axiom in the environment with "Warning: environment contains axiom"
  (`theories/Pipeline.v:133,134,150`); treat either line in the log as a
  failure of rule 3. Hypothesis: primitive strings and arrays, lazy,
  force and cofix trigger it, per the reviewer; no known-bad was run.
- Trusted besides: the Malfunction compiler (`malfunction` 0.7.1) and the
  OCaml back end it calls, the primitive and FFI mappings its loaders
  install ([replacements.md](replacements.md)), `Verified Extract
  Inline` (unverified per its README), every `-unsafe` pass, and the
  plugin, itself built through Rocq's built-in extraction.

## Typed extraction 0.2.1 (Rust, Elm)

- Per reviewer, not opened: `MetaRocq/Erasure/Typed/ExtractionCorrectness.v`
  proves `extract_correct` up to declared assumptions
  (`fake_guard_correct`, `fake_normalization`, `assume_env_wellformed`).
- The Rust and Elm printers are unverified, as are `rustc` or the Elm
  compiler and every type or constant remapping.

## Built-in Extraction

- Unverified: the extractor, every `Extract` directive, the
  `ExtrOcaml*` mappings (`ExtrOcamlNatInt` and `ExtrOcamlZInt` map to
  native `int`, which overflows), the OCaml compiler and runtime.

## `vm_compute` and `native_compute`

- The result is checked by the kernel's conversion, through the bytecode
  or native machine inside the kernel; `rocq check` re-checks with its
  own default machine.
