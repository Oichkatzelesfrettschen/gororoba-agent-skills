---
name: analyze-source-code
description: Source and binary analysis across text, symbol, and structural search, static analysis, ABI inspection, decompilation, symbolic execution, and fuzzing. It establishes code paths, symbol maps, call graphs, cross-compiler behavior, and security-sensitive evidence before edits. It also covers borrowing a mechanism from related implementations, older branches, retained experiments, and external references, re-deriving each borrowed mechanism against the target contract and evidence. Use when locating code paths or symbols before an edit, inspecting a binary, or porting a mechanism from another implementation.
---

# Analyze Source Code

## Operating rule

Build a source map before editing; pick the tool by the evidence
needed, not by novelty. Text search is the entry point, never the
verdict: start with the cheapest tool that can falsify the claim, then
climb only when it leaves an important unknown. When a specific
command recipe is needed, read `references/tool-guide.md` in this
skill's directory.

## Tool routing

| Need | First tools | Escalate when |
|---|---|---|
| Locate files, tokens, names, config, docs | `rg`, `git grep`, `rg --files`, `fd` | text hits do not prove call or data flow |
| Symbols and cross references | `ctags`, `gtags`/`global`, `cscope`, `clangd`/LSP | macros, overloads, generated code, or compile flags matter |
| Call graph or control sketch | `cflow`, `clangd`, `joern` | the flow is type-sensitive, indirect, or security-critical |
| Syntax or API shape | `ast-grep`, `tree-sitter`, `weggli`, `comby` | the rewrite must be semantic or cross-file |
| C/C++ defects | `cppcheck`, `clang-tidy`, `scan-build`, `sparse`, `smatch`, `infer`, `codeql` | the warning needs whole-program dataflow or a custom query |
| Semantic patching | `spatch` | the match must preserve C syntax across many files |
| Metrics and scope sizing | `lizard`, `scc` | metrics contradict ownership or compile inclusion |
| Binary and ABI proof | `readelf`, `nm`, `objdump`, `addr2line`, `gdb`, `ldd` | runtime loading or stripped symbols obscure the path |
| RE and binary diffing | `radare2`, `radiff2`, `rizin`, Ghidra headless, LIEF, `binwalk` | source and symbols are absent or untrusted |
| Runtime syscall/library path | `strace`, `ltrace`, `gdb`, ptrace/Frida tooling | kernel, loader, privilege, or timing is the mechanism |
| Kernel/user tracing | `bpftrace`, BCC tools, `trace-cmd`, LTTng, SystemTap, Perfetto | the failure spans processes, threads, or kernel events |
| Profiling and memory cost | `sysprof`, `heaptrack`, `hotspot` with `valgrind` | cost must be attributed to stack, allocation, or timeline |
| Fuzzing and mutation | AFL++, honggfuzz, radamsa | the oracle or harness is not yet stable |
| Shell/Python/build risk | `shellcheck`, `ruff`, `py_compile`, build introspection | the logic crosses into generated or templated code |

## Preflight

1. Read the repo's instructions and nearby docs first.
2. Identify the exact target path, symbol, feature, or failure.
3. Build or locate `compile_commands.json` when C/C++ tools need real
   flags; prefer repo-provided wrappers.
4. Generate or refresh symbol indexes: ctags, a global/cscope
   cross-reference database, or language-server references. Index in a
   temporary directory unless the repo permits checked-in tag
   databases; remove only index files this run created.
5. Run lexical search for names, env vars, options, comments, tests,
   and docs; then structural search for shapes text search misses.
6. Inspect the generated files and build scripts that decide whether
   the code compiles at all.
7. Record how each important fact was found, not only where.

## Citation shape

Every implementation-affecting claim cites its discovery method:

```text
claim: <specific mechanism>
found_by: <tool and query>
source: <repo-relative path or command output>
confidence: known | hypothesized | speculative
```

Good `found_by` values: `rg --fixed-strings SYMBOL src/`,
`global -r SYMBOL`, `ast-grep --pattern 'if ($X) { $Y }'`,
`clangd textDocument/references on function_name`,
`readelf -d binary | rg NEEDED`.

## Evidence discipline

- Inventory before judging availability: `command -v` for paths,
  `readlink -f` for wrappers (launchers get shadowed), the package
  manager's ownership query for provenance. Record package source and
  executable path when the result becomes durable evidence.
- Record package-to-command mismatches: a package name frequently
  differs from its launcher (capstone -> `cstool`, udis86 -> `udcli`,
  zydis -> `ZydisDisasm`, Ghidra -> the headless launcher). For Ghidra
  automation, resolve and record the headless entrypoint first; GUI
  state is attended context only after a headless project and logs
  exist.
- Keep generated indexes and traces out of commits unless the repo
  treats them as retained evidence.
- Run logic checks host-side (warnings as errors, `lizard`, `cppcheck`,
  `clang-tidy`, libFuzzer under ASan and UBSan) and reserve live tracers for
  the attended on-target run; MSan needs a fully instrumented build.
- For tracing, profiling, fuzzing, and hardware-facing runs, record
  the command, permissions, target, and stop condition; hazardous or
  stateful runs move to the `test-hardware-safely` discipline.
- For GPU work, check the kernel log and loaded module or ICD paths
  before drawing driver conclusions.

## Cross-dialect C adaptation (MSVC-targeted headers, mingw builds)

A codebase built with a mingw-gcc toolchain against MSVC-targeted SDK
headers decides which host analyzers survive by header dialect, not by
project preference:

- GCC-model kernel-lineage analyzers (`sparse`, `smatch`) reject the
  MSVC compatibility headers outright; the path-sensitive analysis
  they would provide comes from `clang-analyzer-*` checks inside
  `clang-tidy` instead, which requires the cross target and MS
  extensions: `--extra-arg=-target --extra-arg=<mingw-triple>
  --extra-arg=-fms-extensions`.
- Tolerant and language-agnostic tools work unchanged: `cppcheck`,
  `lizard`, `cflow`, `scc`, ctags/global/cscope, `weggli`, `ast-grep`,
  `comby`, `semgrep`.
- Scope `clang-tidy` output with `--header-filter` to the owned files,
  or SDK-header noise drowns the signal.
- Pass compile flags as an argv list taken from the compilation
  database's `arguments`, never as a space-joined string: real-world
  defines legally contain spaces and `==`, and naive shell joining
  corrupts them.

## Borrowing a mechanism from related code

Adjacent code, older branches, retained experiments, and external references
suggest mechanisms; they never prove the target supports them. Mine patterns,
then re-derive each against the target contract and evidence.

1. State the target mechanism and its success criterion.
2. List candidate sources (adjacent implementations, superseded versions,
   tests and probes, traces and logs, generated artifacts, specifications,
   fixes in neighboring modules) and classify each: same target and contract,
   same target with a different contract, adjacent target, generic algorithm,
   or historical evidence.
3. Extract the invariant, not the surface syntax. Compare more than two sources
   in a table: source, mechanism, assumption, reusable part, target falsifier.
4. Answer the fit questions before adapting: the same API contract, resource
   lifetime and memory model, language or IR path, hardware primitive, and test
   oracle question; and the result that would show the borrowed mechanism wrong
   here.
5. Synthesize the minimal mechanism that preserves the strongest non-refuted
   content of each source, and record why each rejected pattern was not used.
6. Handle old artifacts by value: keep a measurement whose environment and
   command are known, a failed probe that falsifies a path, a comment that names
   a mechanism found nowhere else, and a generated output whose generator or
   hash chain is recoverable. Supersede a stale conclusion explicitly. Move
   untracked evidence to its durable home or a dated archive before cleaning a
   checkout.

The borrowing is complete when the synthesis names the target invariant, cites
every source used, lists rejected alternatives and falsifiers, and lands the
result in code, tests, docs, evidence, or a root-cause note.

## Noise control

Exclude generated output, build directories, vendored dependencies,
and raw results unless the task is about those surfaces. Start broad
enough to avoid tunnel vision, then narrow to owned paths. Separate
source facts from historical logs, and treat comments as leads until
source, tests, or measurements confirm them.

## Done means

Before editing or reviewing, the map states: the code path and
ownership boundary, the call chain or data path, the build-system
switch that includes it, the tests or probes that exercise it, the
warning and static-analysis surface, the command that proved each
fact, the tool limits, and the remaining unknowns with the next
stronger probe.

## Tools

`references/tool-inventory.md` lists every analysis, disassembly,
emulation, and fuzzing package this skill draws on with the command it
actually runs as -- the launcher name frequently differs from the
package name, so check that column before concluding a tool is
missing. `references/tool-guide.md` holds the command recipes.

`scripts/tier_s_probe.sh REPO_ROOT PATH...` (an absolute `REPO_ROOT`) writes to a fresh directory, printed as `case_dir`, the list `files.list` (the C, C++ and Rust files under each directory argument, and each file argument as given) and the `ctags`, `cscope` and `gtags` indexes it can build from that list, and prints which analysis tools are on `PATH`; remove that directory when done.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).

