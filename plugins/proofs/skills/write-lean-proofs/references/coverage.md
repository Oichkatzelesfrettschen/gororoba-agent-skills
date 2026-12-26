# Coverage of the Lean reference manual

Each chapter of the manual (`Manual/*.lean` of leanprover/reference-manual
at f8022802) against this skill. "Compiled" names the example that
exercises the chapter; "prose" means named with a manual pointer only;
"not covered" is a scope cut, and the manual at
https://lean-lang.org/doc/reference/latest is the source.

| Manual chapter | Covered by |
|---|---|
| `ValidatingProofs`, `Axioms`, `ExternalKernels` | [trust.md](trust.md), [comparator.md](comparator.md); compiled, replayed and compared (`bad/`, `replay/`, `comparator/`); `--paranoid` and `external_kernels` not run |
| `BuildTools` (Lake, Elan) | [toolchain.md](toolchain.md); [commands-generated.md](commands-generated.md) holds every command's help; `lake build`, `lean`, `check`, `env` measured; `pack`, `upload`, scripts, the artifact cache prose |
| `SourceFiles` (modules, imports) | compiled (`Module.lean`); [proof-engineering.md](proof-engineering.md) |
| `Tactics`, `Simp`, `Grind` | compiled subset (`Core.lean`, `mathlib/Structures.lean`); `grind` attributes and options, `simp` sets and simprocs prose |
| `Defs`, `RecursiveDefs` | structural and well-founded recursion compiled (`Core.lean`); `partial`, `unsafe`, `opaque` in the trust table; partial fixpoints not covered |
| `Language` (functions, inductive types, namespaces), `Namespaces`, `Terms` | structures, inductives, mutual inductives compiled; the term language not restated |
| `Types` (universes), `Quotients`, `BasicProps` | compiled (`Advanced.lean`) |
| `Classes`, `Coercions` | classes, `outParam`, priorities compiled; coercion insertion prose |
| `NotationsMacros`, `Elaboration`, `Attributes` | macros and `elab` compiled (`Advanced.lean`); custom syntax categories and elaborator internals not covered |
| `Interaction` (`#check`, `#eval`, `#print`, `#guard_msgs`) | compiled (`Core.lean`) |
| `Linters` | `--wfail`, the unused-variable linter measured; `lake lint` prose |
| `ErrorExplanations` | a table of common messages in [proof-engineering.md](proof-engineering.md) |
| `BasicTypes`, `Iterators` | `Nat`, `Int`, `Fin`, `BitVec`, `List` used in examples; arrays, strings, hash maps, iterators not covered |
| `Monads`, `IO`, `Runtime`, `ExtractExamples` | not covered: programming and runtime, outside proof work |
| `MVCGen`, `VCGen` | not covered: monadic program verification; named in [versions.md](versions.md) |
| `SupportedPlatforms`, `Papers`, `Intro` | not covered |
| `Releases` | [versions.md](versions.md) for 4.30 to 4.35 and measurements on 4.38 |

Outside the manual: Mathlib has its own documentation and conventions;
this skill compiles one line per Mathlib tactic it names and records the
homes of the structures in [libraries.md](libraries.md).
