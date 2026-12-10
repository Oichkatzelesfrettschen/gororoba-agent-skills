# Coverage of the Rocq 9.3 reference manual

Each source file of the manual (`doc/sphinx` at tag V9.3.0) against this
skill. "Compiled" names the example that exercises the chapter; "prose"
means named with a manual pointer only; "not covered" is a scope cut,
and the manual at https://rocq-prover.org/doc/v9.3/refman is the source.

| Manual file | Covered by |
|---|---|
| `practical-tools/coq-commands.rst` | [toolchain.md](toolchain.md); [commands-generated.md](commands-generated.md) holds every option |
| `practical-tools/utilities.rst` (makefile, dune, dep, doc) | [toolchain.md](toolchain.md), measured for `rocq makefile` and dune; `rocq doc` prose |
| `practical-tools/coqide.rst` | not covered: no IDE in an agent session |
| `proof-engine/vernacular-commands.rst` | Search and Print Assumptions compiled (`search.v`, `bad/`); Fail, Timeout, Instructions, AllocLimit measured once and described; the rest prose |
| `proof-engine/tactics.rst`, `proofs/writing-proofs/*.rst` | compiled subset (`automation.v`, `hints.v`); [proof-engineering.md](proof-engineering.md) |
| `proofs/automatic-tactics/auto.rst`, `logic.rst` | hints and databases compiled (`hints.v`); `tauto`, `firstorder` prose |
| `addendum/micromega.rst`, `ring.rst` | `lia`, `nia`, `lra`, `ring`, `field` compiled; `psatz`, `nsatz` prose |
| `addendum/nsatz.rst` | not covered |
| `proof-engine/ssreflect-proof-language.rst` | `rw` compiled (`ssr_ltac2.v`); idioms prose |
| `proof-engine/ltac.rst` | prose |
| `proof-engine/ltac2.rst` | definitions, `Ltac2 Eval`, `ltac1:(...)` compiled; the standard library of Ltac2 not covered |
| `language/core/modules.rst`, `language/module-system.rst` | compiled (`advanced.v`) |
| `language/core/records.rst`, `variants.rst`, `inductive.rst` | compiled (`syntax_9_3.v`, `hints.v`) |
| `language/core/coinductive.rst` | compiled (`advanced.v`) |
| `language/core/primitive.rst` | ints and floats compiled (`advanced.v`); arrays and strings not covered |
| `language/core/sorts.rst`, `addendum/sprop.rst`, `addendum/universe-polymorphism.rst` | compiled subset (`sorts.v`); sort polymorphism and elimination constraints prose ([versions.md](versions.md)) |
| `language/core/sections.rst`, `assumptions.rst`, `definitions.rst`, `conversion.rst`, `basic.rst` | `Proof using`, opacity and reduction in [proof-engineering.md](proof-engineering.md) and [performance.md](performance.md); the calculus itself not restated |
| `language/cic.rst` | not covered: the typing rules are the manual's |
| `language/extensions/*.rst` (implicit arguments, `Arguments`, match, evars, canonical) | `Arguments`, canonical structures compiled; the rest prose |
| `addendum/type-classes.rst` | compiled (`advanced.v`, `hints.v`) |
| `addendum/generalized-rewriting.rst` | compiled (`advanced.v`) |
| `addendum/implicit-coercions.rst`, `canonical-structures.rst` | compiled (`advanced.v`) |
| `addendum/extraction.rst` | the skill `extract-verified-rocq-code` (`references/pipelines.md`, `trust-bases.md`); compiled there (`examples/builtin/`) |
| `addendum/program.rst` | `dependent destruction` and its axiom measured; `Program` itself not covered. Equations is the route used here |
| `addendum/rewrite-rules.rst` | the trust row only ([trust.md](trust.md)) |
| `addendum/extended-pattern-matching.rst`, `miscellaneous-extensions.rst` | not covered |
| `addendum/parallel-proof-processing.rst` | `-vos`/`-vok` measured; asynchronous proofs not covered |
| `user-extensions/syntax-extensions.rst` | `Locate` and scopes prose; writing notations not covered |
| `user-extensions/proof-schemes.rst` | `Scheme All`, `Register Scheme` prose ([versions.md](versions.md)) |
| `using/libraries/funind.rst` | not covered: Equations replaces `Function` here |
| `using/libraries/writing.rst`, `using/tools/coqdoc.rst` | not covered |
| `changes.rst` | [versions.md](versions.md) for 9.0 to 9.3 |

Outside the manual: Equations and MathComp have their own documentation;
this skill compiles a small use of Equations and records the MathComp
2.6 import and warning behavior it measured.
