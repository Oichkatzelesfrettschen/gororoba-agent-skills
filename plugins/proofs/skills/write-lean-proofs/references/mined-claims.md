# Claims mined from public Lean skills, with verdicts

Fifteen public agent skills were read as untrusted text on 2026-11-15;
nothing from them was installed or executed, and no text was copied. A
worker listed 200 claims with their source lines; every row below was
then opened at the cited line by the author of this file, and its
verdict was measured on Lean 4.35.0 or read from the reference manual.
Advice from any other skill or tutorial gets the same treatment before
use: open the line, then run it.

Paths are relative to each repository at the commit named;
`cf` abbreviates `plugins/lean4/skills/lean4/references` of
cameronfreer/lean4-skills.

## Sources

| Repository | Commit | License (GitHub) | Shape |
|---|---|---|---|
| cameronfreer/lean4-skills | 3f913c66 | MIT | one skill with a large reference set, commands and subagents |
| thehalleyyoung/lean4-skills-upgraded | ee8beee6 | none stated | a fork adding a done-gate script and evaluations |
| r-irbe/proof-skills | cfa6435c | Apache-2.0 | multi-prover handbooks and gate tables |
| shentufoundation/openmath-skills | 31a96f63 | Apache-2.0 | Lean benchmark and theorem skills |
| synthetic-sciences/openscience | 12bdccf1 | Apache-2.0 | `lean4-mathlib` |
| leanprover/lean4 | 9ecf584d | Apache-2.0 | `stage2-build`, for work on Lean itself |
| FormalizedFormalLogic/Foundation | fbcfee52 | Apache-2.0 | `lean4-update`, a toolchain-bump procedure |
| plclub/sf-in-lean | f784fe9f | Apache-2.0 | `proofread` |
| Verified-zkEVM/clean | 71cd9a32 | MIT | `lean-mcp` |
| joelreymont/pz, flonat/flonat-research, beita6969/ScienceClaw, parcadei/Continuous-Claude-v3 | 83aa0ae9, fbb0d35d, 6a9907dc, d07ff4b0 | MIT | single project skills |
| benbrastmckie/nvim, mit-pdos/perennial | a9e0513e, ddc0f0ac | none stated | `skill-lake-repair`, `land` |

## Adopted, with the line and the check that confirmed each

| Claim | Source line | Confirmed by |
|---|---|---|
| `lake lean FILE` "builds the file's imports and then runs Lean on" it, where `lake env lean` does not | `cf/cycle-engine.md:63` | `lake help lean` |
| "Guard each theorem with `#guard_msgs in #print axioms <declaration>`" | r-irbe `templates/core/Template_FinalCheck.md:19` | measured (`examples/good/Core.lean`): a changed axiom list fails the build |
| A `native_decide` proof depends on `<thm>._native.native_decide.ax_1_1` | r-irbe `references/handbooks/lean-math-discrete-handbook.md:1340` | measured: `t2._native.native_decide.ax_1_1`; 4.38 also wants `trustEvalAsAxioms` |
| An axiom-closure gate over the three standard axioms, with kernel replay | r-irbe `references/handbooks/lean-verification-gate-handbook.md:4`, `:14`, `:22` | manual, "Validating a Lean Proof"; measured replay rejection ([trust.md](trust.md)) |
| `lean -Dtrace.profiler=true -Dtrace.profiler.output=FILE` | `cf/profiling-workflows.md:38` | measured: writes the profile |
| A toolchain bump "centered on comparing `lake build` warnings before and after" | Foundation `.agents/skills/lean4-update/SKILL.md:8`, `:18` | adopted in [versions.md](versions.md) |
| Files open with `module`, then `public import` and `import` blocks | `cf/mathlib-guide.md:347`, `:354`; `cf/mathlib-style.md:26` | measured (`examples/good/Module.lean`); Mathlib v4.35.0 files start with `module` |

## Refuted

| Claim | Source line | Evidence |
|---|---|---|
| `bv_decide` in the tier of "Kernel-verified finite bitvector and decidable propositions" | r-irbe `references/protocols/lean4-tactic-hierarchy.md:12` | measured: a goal that reaches the SAT solver adds `bvd._native.bv_decide.ax_1_5` |
| "Replace `decide` with `native_decide`" as a repair step | `cf/compiler-guided-repair.md:263` | it adds an axiom; `examples/bad/NativeFalse.lean` proves `False` through one; `decide +kernel` is the axiom-free repair (measured) |
| A done-gate over source text: `AXIOM_RE = re.compile(r"(?m)^\s*axiom...")`, and `lake_ok = True if skip_lake` | thehalleyyoung `scripts/verify_done.py:28`, `:117` | a regex misses `native_decide`, imports and `debug.skipKernelTC`; with `--skip-lake` it passes with nothing compiled |
| `lake build && grep "depends on axioms" output` as the axiom check | parcadei `.claude/skills/prove/SKILL.md:152` | `lake build` prints an axiom list only where a file holds `#print axioms`; an empty result reads clean |
| Success defined as "Compiled without errors, no `sorry` remains" | openmath `skills/openmath-lean-benchmark/AGENTS.md:285` | measured: `examples/bad/NativeFalse.lean` and the replay case compile with no error and no `sorry` |
| `lean --run MyFile.lean` to "check a file"; `lake env lean --run <<EOF`; "compilable by LEAN4 (`lean --make`)" | ScienceClaw skill `:136`; `cf/axiom-elimination.md:26`; openmath `.../openmath-lean-benchmark/AGENTS.md:229` | `--run` calls `main`; `lean --help` of 4.35 lists no `--make` |
| A docstring "For now, accepting as axiom" as style, and a section "When to Keep Axioms" | `cf/mathlib-style.md:352`; `cf/axiom-elimination.md:251` | an axiom changes what the theorem means; gororoba-math forbids them on `main` |
| A repair skill that adds "match cases with sorry placeholders" | benbrastmckie skill `:102`, `:146` | measured: `lake build` exits 0 on a `sorry`; the theorem is unproved |
| Mathlib required at `@ "master"` | ScienceClaw skill `:94` | an unpinned revision moves the toolchain under a retained result |
| `set_option maxHeartbeats 1000000 in  -- 10x normal` | `cf/performance-optimization.md:543` | measured default 200000, so 5x |

## A sixteenth source: openai/math

The Lean tree of openai/math at 7ef5c0cc (Apache-2.0) is a library, not
a skill; its build layout and its comparator challenges are mined in
[comparator.md](comparator.md), each practice with a verdict.

## Left out

- MCP calls (`lean-lsp.lean_goal`, clean skill `:26`): this skill
  assumes no Lean MCP server; `lean --json` and `lake lean` cover the
  scripted path.
- `curl ... | sh` installers (ScienceClaw skill `:22`, parcadei skill
  `:25`) and `rm -rf .lake` recovery (pz skill `:25`; Foundation skill
  `:24`): a piped installer runs unread code, and a
  recursive delete of a build tree cannot be undone. A damaged build tree is moved
  aside (`trash-put` or a rename) and rebuilt.
- `mk_all` (cameronfreer `commands/checkpoint.md:16`): it is Mathlib's
  executable, absent from a project that does not provide its own.
- Multi-agent tournament and resume machinery: delegation follows the
  `orchestrate-claude-subagents` skill of the orchestration plugin.

## What this skill adds beyond the mined set

No mined source covers `lake check` and `lake comparator` with the
checkers shipped in 4.35, `lake build --wfail` as the gate, the
`_native.bv_decide` axiom, a declaration of type `False` that passes the
build and `#print axioms` and fails kernel replay, a compiled proof of
`False` through `implemented_by`, measured option defaults, or the
Mathlib homes of the
hypercomplex and p-adic structures with the gap at Cayley-Dickson. Those
are [toolchain.md](toolchain.md), [trust.md](trust.md),
[performance.md](performance.md) and [libraries.md](libraries.md).
