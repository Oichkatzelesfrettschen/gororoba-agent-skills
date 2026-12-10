# Directives and loaders that replace generated code

`Print Assumptions` reports logical axioms. None of the mechanisms below
is a logical axiom, so a closed report says nothing about them. Search
every loaded source and every loaded library file for them, and list
each hit in the trusted base with the target code it names.

| Route | Directives | Run on import (installed files) |
|---|---|---|
| built-in | `Extract Constant`, `Extract Inlined Constant`, `Extract Inductive`, `Extraction Implicit`, `Extract Foreign Constant` | `ExtrOcamlBasic`, `ExtrOcamlNatInt`, `ExtrOcamlZInt`, `ExtrOcamlString` and the other `Extr*` modules a source requires |
| CertiRocq | `CertiRocq Register [...] Include [...]`, `CertiRocq Extract Inductives [...]`, `CertiRocq Extract Inductive To Constants [...]`, and the `Extract Constants [...] Include [...]` clause of `Compile`, `Run`, `Eval` and `Show IR` (`plugin/g_certirocq.mlg`) | `Plugin/Loader.v`: `CertiRocq Extract Inductives [ bool => "bool" [ 1 0 ] ]`; `Plugin/GMP.v`: axioms registered to GMP C functions; `PrimInt63`, `PrimFloats`, `PrimString`, `RocqMsgFFI` |
| verified extraction | `Verified Extract Constants [...] Packages [...]`, `Verified Extract Inductives [...]` (verified reordering, per its README), `Verified Extract Inductives To Constants [...]`, `Verified Extract Inline [...]` (unverified, per its README) (`g_verified_extraction.mlg:50-63`) | `Loader.v`: `bool` reordering; `Extraction.v` exports `PrimInt63`, `PrimFloat`, `PrimArray`, `PrimString`, `RocqMsgFFI`; `OCamlFFI.v` |

Measured: `examples/builtin/extract_override.v` prints
`Closed under the global context` for `two := 2` and extracts
`let two = 666` after `Extract Constant two => "666"`.

A search pattern that covers the three routes:
`grep -n -E '\b(Extract|Extraction Implicit|CertiRocq (Register|Extract)|Verified Extract)\b|Require( Import| Export)? .*Extr'`
over the sources and the loaded library files; a hit inside a library
file counts as much as one in the project. Measured on 2026-11-16: it
hits `examples/builtin/extract_override.v` (2 lines), CertiRocq's
`Plugin/Loader.v` (1) and verified extraction's `Loader.v` (2), and
misses `rocq/open/theories/Prelude.v` of gororoba-math. A hit on
`Require Extraction` itself loads the extractor and replaces nothing.
