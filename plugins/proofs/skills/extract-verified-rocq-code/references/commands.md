# Commands and options of the extraction plugins

Opened on 2026-11-16 in the tagged sources: CertiRocq
`plugin/g_certirocq.mlg` (options at lines 87-104, commands at 148-231)
and `plugin/certirocq.ml` at `v0.9.1+9.1`; rocq-verified-extraction
`lib/rocq_verified_extraction_plugin/lib/g_verified_extraction.mlg`
(lines 50-88) and its README at `v1.0.0-9.1`. The `Include` clause adds
`-cclib` link arguments to the C build (`certirocq.ml:862-863`). Only
`CertiRocq Compile f.` and `Verified Extraction f.` without options were
run here.

## CertiRocq

Commands: `CertiRocq Compile [opts] f.`, `CertiRocq Compile Wasm [opts] f.`,
`CertiRocq Run`, `CertiRocq Eval`, `CertiRocq Show IR`, `CertiRocq FFI`,
`CertiRocq Generate Glue [...]`, `CertiRocq Register`,
`CertiRocq Extract Inductives`, `CertiRocq Extract Inductive To Constants`,
`CertiRocq -help`; the tactic `certirocq_eval` and the notations
`CertiEval` and `CertiEvalTyped` (`Plugin/Loader.v`), which pass
`-unsafe-erasure`.

| Option | Class | Effect |
|---|---|---|
| `-unsafe-erasure` | semantic, outside the proved path | enables all five unsafe erasure passes: `cofix_to_lazy`, `inlining`, `unboxing`, `betared`, `inductives_extraction` (`certirocq.ml:320-344`) |
| `-typed-erasure` | semantic | typed erasure in place of the default erasure |
| `-bypass_qed` | semantic, input | passed as `~bypass` to MetaRocq's `quote_term_rec` (`certirocq.ml:378-381`), so quotation reads opaque `Qed` bodies; `CertiRocq FFI` always quotes this way (line 1009) |
| `-cps` | semantic | selects the CPS C back end in place of the default direct one |
| `-O N` | semantic | optimization level (default 1; 0 disables lambda lifting) |
| `-config N`, `-dev N` | semantic | ANF configurations ("To measure different ANF configurations. Not for user purposes", `g_certirocq.mlg`) and developer passes |
| `-time`, `-time_anf`, `-debug` | diagnostic | timing and debug output |
| `-ext`, `-file`, `-prefix`, `-build_dir`, `-toplevel_name`, `-args` | output routing | file names, directories, FFI prefixes, glue arity |

## Verified extraction

Commands: `Verified Extraction [opts] f.` or `(f1, f2, ...)`; directives in
[replacements.md](replacements.md); `MetaRocq Run Print mli f.` prints an
`.mli` through an unverified generator.

| Option | Class | Effect |
|---|---|---|
| `-unsafe` (all, or `cofix-to-lazy`, `inlining`, `unboxing`, `betared`) | semantic, outside the proved path | unverified optimizations; `inlining` honors `Verified Extract Inline` |
| `-typed` | semantic | typed extraction for more argument removal |
| `-bypass-qeds` | semantic, input | reifies `Qed` bodies; remaining axioms become external calls to implement in `Axioms.ml` |
| `-compile`, `-compile-plugin`, `-compile-with-coq`, `-optimize` (`malfunction -O2`), `-load`, `-run` | build and run | each adds the Malfunction and OCaml toolchain to the trusted base |
| `-time`, `-verbose`, `-fmt` | diagnostic | |
