# Claims mined from public Rocq skills, with verdicts

Thirteen public agent skills were read as untrusted text on 2026-11-15;
nothing from them was installed or executed, and no text was copied. A
worker listed 159 claims with their source lines; every row below was
then opened at the cited line by the author of this file, and its
verdict was measured on Rocq 9.3.0 or read from the 9.3 manual. The
author's first draft, written from shortened views of the worker's
rows, named the wrong source for three claims; opening the lines
corrected them. Advice from any other skill or tutorial gets the same
treatment before use: open the line, then run it.

Paths are relative to each repository at the commit named.

## Sources

| Repository | Commit | License | Shape |
|---|---|---|---|
| LLM4Rocq/rocq-skills | 11cbe880 | LICENSE file Apache-2.0; README line 91 says MIT | one large skill with references, commands, agents and scripts |
| jialunzhang-psu/rocq-mcp | ea268563 | Apache-2.0 | an MCP server with narrow skills |
| shentufoundation/openmath-skills | 31a96f63 | Apache-2.0 | `rocq-setup`, `-proof`, `-dune`, `-ssreflect`, `-extraction`, `-mwe`, `-bisect` |
| r-irbe/proof-skills | cfa6435c | Apache-2.0 | multi-prover handbooks |
| ejgallego/rocq-beam | 467c6fad | Apache-2.0 | one skill for a proof-search tool |
| OutlineDriven/odin-claude-plugin | 8ce0e87a | Apache-2.0 | `writing-rocq-proofs` |
| synthetic-sciences/openscience | 12bdccf1 | Apache-2.0 by the GitHub API | `coq` |
| nandhagk/galois | 48bb622a | MIT | project skill with style rules |
| Alasdair/checkrocq | fcd9d7e1 | BSD-2-Clause | `check-rocq` |
| formal-land/rocq-of-rust | ca1374ae | none stated | build troubleshooting |
| PROgram52bc/agent_skills | be60ed3e | none stated | its `SKILL.md` is byte-identical to LLM4Rocq's (`cmp`) |
| canonical/squeeze-loop | 78e04177 | none stated | a near copy of the LLM4Rocq skill (40 diff lines) |
| fderepas/pycsl | f552646c | none stated | Why3-generated obligations |

## Adopted, with the line and the check that confirmed each

| Claim | Source line | Confirmed by |
|---|---|---|
| A finished run is not an axiom-free result: "`Completed` does **not** mean axiom-free" | rocq-mcp `crates/rocq-mcp/COMMANDS.md:24` | measured: `Closed under the global context` is the closed reading ([trust.md](trust.md)) |
| `rocq check` is a standalone checker that re-verifies compiled `.vo` files | openmath `skills/rocq-proof/docs/cli.md:11` | measured: context summary |
| A `vos` build "skips proof checking" | openmath `skills/rocq-dune/references/guide.md:384` | measured: exit 0 on a false `Qed` proof |
| `From Stdlib Require Import Lia PeanoNat ZArith.` | rocq-mcp `skills/rocq-stdlib-lemmas/SKILL.md:22` | measured: no warning; `From Coq` warns |
| The dune stanza `rocq.theory` | rocq-mcp `skills/rocq-dune-loadpath/references/patterns.md:6` | measured: builds on dune 3.23.1 with `(using rocq 0.11)` |
| `-I` adds to the OCaml load path, for plugins | openmath `skills/rocq-proof/docs/cli.md:22` (rocq-mcp `skills/rocq-dune-loadpath/SKILL.md:18` calls it a load-path entry) | `rocq compile --help`: "look for ML files in dir" |
| "Never change statements or add axioms without explicit permission" | LLM4Rocq `plugins/rocq/skills/rocq/SKILL.md:20` | adopted as a boundary of this skill |

## Refuted

| Claim | Source line | Evidence |
|---|---|---|
| `native_decide` as a Rocq tactic that "compiles the decision procedure to native code" | openmath `skills/rocq-proof/references/guide.md:183`, `:195`, and its `SKILL.md:6` | measured: `The reference native_decide was not found in the current environment`; it is a Lean tactic |
| `Proof. admit. Qed.` as a stub, "MUST use `admit` inside `Proof. ... Qed.`" | openmath `skills/rocq-mwe/references/guide.md:114`, `:124` | measured: `examples/bad/admit_qed.v` fails to compile |
| `rocq -e '...'` as the install check | three openmath skills: `skills/rocq-setup/references/guide.md:332`, `:448`; `skills/openmath-rocq-theorem/SKILL.md`; `skills/rocq-mathcomp-build/references/guide.md` | measured: `Unknown subcommand -e` |
| A file-wide axiom audit by script | LLM4Rocq `plugins/rocq/lib/scripts/check_axioms.sh`: the per-declaration loop body at lines 65 to 69 is a no-op, line 72 greps `Axiom`, `Parameter`, `Conjecture`, and line 38 allow-lists names that include ordinary lemmas (`Rplus_comm`) | misses `Admitted`, `bypass_check`, flags and imports; each is caught by `Print Assumptions` or `rocq check -o` (measured) |
| `(flags :standard -w all)` under the comment "or silence all warnings" | openmath `skills/rocq-dune/references/guide.md:254` to `:257` | `-w all` enables every warning; `-quiet` implies `-w "-all"` (help) |
| `omega` listed beside `lia`, with `Require Import Omega.` | LLM4Rocq `.../references/tactics-reference.md:35`, `:105` | measured: `The reference omega was not found` |
| `(using coq 0.8)` and `coq.theory` as the project form | openmath `skills/rocq-dune/references/guide.md:16`, `:24` | pre-9.0 spelling; 9.3 requires dune 3.21 for `rocq.theory` (changes 9.3) |
| `ClassicalEpsilon` among "Axioms That Are SAFE for Extraction" | openmath `skills/rocq-extraction/references/guide.md:107`, `:115` | `epsilon` returns data, so it has no realizer; only `Prop` axioms are erased (manual, "Program extraction") |
| `Set Universe Polymorphism.` at the top of the file as the fix for a universe inconsistency | LLM4Rocq `.../references/compilation-errors.md:104`; openmath `skills/rocq-mwe/references/guide.md:329` | it changes every later definition; `#[universes(polymorphic)]` scopes it to one (measured) |
| A fixed table of "standard" axioms including `NNPP` and `proof_irrelevance` | LLM4Rocq `.../references/axiom-elimination.md:14`, `:17` | the accepted list is a per-project record; `Reals` alone adds two axioms (measured) |
| `From mathcomp Require Import all_ssreflect.` | openmath `skills/rocq-ssreflect/references/guide.md:39`; LLM4Rocq `.../references/tactic-patterns.md:99` | measured: deprecated since MathComp 2.5.0, "Use 'boot' and/or 'order' instead" |

## Left out

- MCP tool calls (`rocq_verify`, `rocq_query`, LLM4Rocq `SKILL.md:95`
  to `:96`) and proof-search servers: this skill assumes none; every check here runs through the `rocq` command line.
- Unsourced numbers: "30-40% reduction typical" and "93% false positive"
  (LLM4Rocq `.../references/proof-golfing.md:10`, `:60`).
- Snapshots by `git stash push` (LLM4Rocq `.../references/cycle-engine.md:111`):
  one stash ref is shared by every worktree of a repository, so a concurrent
  session can pop the snapshot; commit to a scratch branch.
- `-impredicative-set` as one project's build flag (rocq-of-rust skill,
  lines 12 and 18): it changes the theory.

## What this skill adds beyond the mined set

No mined source targets 9.3, lists the checks a flag can bypass with what
each report prints, measures `-w` exit statuses, names the stdlib axioms
as `Print Assumptions` prints them, shows that `dependent destruction`
adds an axiom, or records which libraries the solver accepts on a 9.3
switch. Those are [toolchain.md](toolchain.md), [trust.md](trust.md),
[versions.md](versions.md) and [libraries.md](libraries.md).
