---
name: extract-verified-rocq-code
description: Turn proved Rocq definitions into running code and state what the result rests on - built-in Extraction to OCaml on Rocq 9.3, CertiRocq to C or Wasm and MetaRocq verified extraction to Malfunction and OCaml on their Rocq 9.1 switches, the Rust, Elm and smart-contract extractors, the plugin commands and options and which of them change semantics, the proof status and trusted base of each route, the replacement directives Print Assumptions cannot see, and pinning the final artifact. Use when extracting or compiling Gallina to OCaml, C, Wasm or Rust, choosing a route, auditing a claim that extracted code is verified, or touching rocq/open/extraction and its golden files.
---

# Extract verified Rocq code

Proofs hold of Gallina terms. Extracted code inherits them only through a
pipeline, and every pipeline here has unverified parts. This skill names
them per route, from three opam switches and the
packages' tagged sources (read 2026-11-16). Proof work itself follows
`write-rocq-proofs`.

Build the switches on a machine that may run long builds:
[references/pipelines.md](references/pipelines.md) lists the packages and versions each one holds, which is
what `opam switch create` and `opam install` need. The examples script reads the switch names from
`ROCQ_SWITCH` (default `rocq-9.3`), `CERTIROCQ_SWITCH` (default `rocq-certirocq`) and `VERIFIED_EXT_SWITCH`
(default `rocq-verified-ext`). No
release of CertiRocq or verified extraction supports Rocq 9.3, and
CertiRocq's development branches do not build on 9.3.0 (measured
2026-11-16, [references/pipelines.md](references/pipelines.md)), so
extraction through them runs on 9.1 and everything else on 9.3.

## Route by need

| Need | Route | Proof status | Switch | Command |
|---|---|---|---|---|
| OCaml, Haskell or Scheme to read, link or translate | built-in `Extraction` | unverified extractor | `rocq-9.3` (Rocq 9.3.0) | `From Stdlib Require Extraction.` then `Recursive Extraction f.` |
| C | CertiRocq 0.9.1+9.1 | partially verified: its README says large parts are verified and others are not; the package holds no C back-end correctness theorem, and both back ends admit the float-conversion obligation | `rocq-certirocq` (Rocq 9.1.1) | `From CertiRocq.Plugin Require Import CertiRocq.` then `CertiRocq Compile f.` |
| Wasm | CertiRocq 0.9.1+9.1 | the LambdaANF-to-Wasm step has a theorem, `LambdaANF_Wasm_related`, resting on classical axioms, primitive-integer axioms and five WasmCert SIMD axioms (measured); the earlier passes are partially verified as for C | `rocq-certirocq` | `CertiRocq Compile Wasm f.` (not run) |
| OCaml through verified erasure | MetaRocq verified extraction 1.0.0+9.1 to Malfunction | verified pipeline theorem upstream, with declared axioms, one `Admitted` lemma and unverified options; the theorem's assumptions were not printed ([references/trust-bases.md](references/trust-bases.md)) | `rocq-verified-ext` (Rocq 9.1.1) | `From VerifiedExtraction Require Import Extraction.` then `Verified Extraction f.` |
| Rust or Elm | typed extraction 0.2.1 | verified typed erasure, unverified printers | none | not run |
| a decision inside a proof | `vm_compute` on a boolean function | converted by the bytecode machine inside Rocq; `rocq check` without `-bytecode-compiler yes` re-checks it with the checker's own reduction | any | no extraction |

A source that a 9.1 route compiles must also compile on Rocq 9.1.1, so it
avoids the 9.3 syntax of `write-rocq-proofs/references/versions.md`.

## Verdict rule

Extracted code is never "verified" without qualification here. Say
"correct relative to TRUSTED-BASE", and only when all five hold:

1. **Specification.** A named theorem relates the exact extracted root
   to its specification (`forall x, pre x -> post x (f x)`), it passes the
   verdict rule of `write-rocq-proofs`, and the report names the root and
   the theorem by qualified name and source digest. A closed
   `Print Assumptions f` shows dependency closure, not correctness.
2. **Assumptions.** `Print Assumptions` on the root and on the
   specification theorem lists only the project's accepted axioms, and no
   informative axiom is reachable from the root. Built-in extraction of
   one exits 0 and emits `failwith "AXIOM TO BE REALIZED ..."` with the
   warning `extraction-axiom-to-realize`; compile with
   `-w +extraction-axiom-to-realize` (or `-w +default`) so it fails
   (measured, `examples/builtin/axiom_realize.v`).
3. **Replacements.** The inventory of every directive and loader that
   replaces or remaps code on this route is empty or each entry is named
   in the trusted base. `Print Assumptions` sees none of them
   ([references/replacements.md](references/replacements.md)): the
   route's own loaders already run some on import.
4. **Route.** The trusted base names the route's unproved parts from
   [references/trust-bases.md](references/trust-bases.md), and every
   option used is classified in [references/commands.md](references/commands.md);
   a semantic option outside the proved path is in the trusted base.
5. **Artifact.** The final executable, not only the generated source, is
   pinned and exercised: switch export, package versions, digests of the
   generated files including headers, of the runtime, glue and FFI files,
   the compiler and linker with their arguments, the binary's digest, and
   a correspondence run of that binary against an independent reference
   on known-good and known-bad inputs (property or mutation checks where
   the domain allows).

Without the specification theorem, say "extracted from a closed
definition" and nothing stronger.

## In gororoba-math

`rocq/open/Makefile` holds the targets (`extract`, `extract-check`,
`extract-c`, `extract-r2vb-c`, `extract-r2vb-check`,
`test-r2vb-correspondence`, `extract-c-check`); `ci/check_rocq.sh` runs
`extract-check`, and the CertiRocq targets run on demand under the
`rocq-certirocq` switch. They use the default CertiRocq back end (no
`-cps`) and pin the emitted `.c` and `.h`, the glue and the 21 runtime
sources by sha256 under `extraction/golden/`; the prebuilt runtime
objects, gcc and the switch packages are recorded, not compared. By
rules 4 and 5 the output is "correct relative to" a base that includes
the unproved C back end, the runtime and gcc, which the headers of
`ExtractFP24Admit.v` and `ExtractR2VBDP4.v` name
([references/pipelines.md](references/pipelines.md)).

## Check the rows

`sh scripts/check-examples.sh` replays the examples on whichever of the
three switches the host holds, checking each switch's Rocq version; an
absent switch reports `not run` and exit 3.

## References

| Read | Before |
|---|---|
| [references/pipelines.md](references/pipelines.md) | choosing a route, installing a switch, running a gororoba-math extraction target |
| [references/trust-bases.md](references/trust-bases.md) | naming what a result rests on |
| [references/replacements.md](references/replacements.md) | auditing directives and loaders that change generated code |
| [references/commands.md](references/commands.md) | using a CertiRocq or verified-extraction command or option |

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
