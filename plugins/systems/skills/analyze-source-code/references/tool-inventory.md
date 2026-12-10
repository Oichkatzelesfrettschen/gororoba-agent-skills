# Tool inventory: source, binary, and structural analysis

Each row is a package this skill draws on, named as Arch Linux packages it (other
distributions rename some); none is assumed installed, so check a launcher with
`command -v` before relying on it. The
`Runs as` column is the actual launcher name, which frequently
differs from the package name -- check this column before
concluding a tool is absent. A parenthesized `Runs as` cell is a note in place of a launcher, such as how the tool is
reached (a library, binding or plugin path to import or load, where its files live, how it is built), why the row
does not apply or the package is to be avoided, or `(unknown)` for a launcher not yet identified.

A row describes a package where it is installed, and the inventory spans more than one host: `command -v LAUNCHER` on
the current host decides presence, and a step that needs an absent launcher reports `not run` with the package name.

| Package | Runs as | Purpose |
|---|---|---|
| afl++ | `afl-fuzz` | Coverage-guided fuzzing suite and AFL++ primary executable |
| afl-utils | `afl-collect`, `afl-minimize` | Crash sample processing, fuzz-job management, and corpus reduction for AFL use |
| angr | (python-site-packages) | Python binary-analysis and symbolic-execution framework |
| angr-management | `angr-management` | GUI for angr projects, control-flow views, and symbolic-analysis setup |
| ast-grep | `ast-grep` | Tree-sitter-backed structural search and rewrite for source-shape queries |
| bear | `bear` | Build wrapper that emits compile_commands.json for clangd, clang-tidy, infer, and scan-build |
| beebug | `beebug` | Binary exploitation and debugging helper requiring scope verification |
| binaryninja-free | `binaryninja` | Optional Binary Ninja free-tier GUI disassembler for cross-tool validation |
| bindead | `bindead` | Static binary analyzer for low-level program reasoning where available |
| binutils | `addr2line`, `nm`, `objdump`, `readelf` | ELF disassembly, symbols, relocations, and address mapping |
| cafebabe | `cafebabe` | Java class-file parser and bytecode inspection helper |
| capstone | `cstool` | Multi-architecture disassembly engine and CLI for opcode decoding |
| cargo-bloat | `cargo-bloat` | Attributes compiled binary size to crates and functions; identifies which dependency dominates a link unit |
| cargo-depgraph | `cargo-depgraph` | Emits the workspace dependency graph in Graphviz form for feature-gating and closure-trimming decisions |
| cargo-llvm-lines | `cargo-llvm-lines` | Counts LLVM IR lines per generic instantiation; finds monomorphization blowup behind slow compiles and large objects |
| cargo-modules | `cargo-modules` | Renders the module tree and inter-module dependencies of a crate; guides moving binary bodies into library modules |
| ccheck | (avoid; no trusted package identity; treat as a cppcheck typo) | No package of this name is known; use cppcheck |
| cflow | `cflow` | Static C call graph generator for caller and callee reconnaissance |
| checksec | `checksec` | Checks binary and kernel hardening features |
| clang | `clang`, `clang++`, `clangd` | C/C++ compiler, language server, diagnostics, and sanitizer frontend |
| clang-tools-extra | `clang-tidy`, `scan-build` | Clang linting and path-sensitive static analysis tools |
| cloc | `cloc` | Source, comment, and blank-line accounting for size baselines |
| coccinelle-bin | `spatch` | Semantic patching for large C source-tree transformations |
| codeql | `codeql` | Code-property graph and data-flow security analysis |
| comby | `comby` | Language-aware structural search and mechanical rewrite tool |
| cppcheck | `cppcheck`, `cppcheck-htmlreport` | Broad C/C++ static analyzer plus optional HTML report generator |
| cscope | `cscope` | C symbol, caller, callee, and text cross-references |
| ctags | `ctags`, `readtags` | Symbol indexing and tag queries for source navigation |
| diffoscope | `diffoscope` | Deep structural diffing of binaries, archives, firmware, and build artifacts |
| elfutils | `eu-objdump`, `eu-readelf`, `eu-stack` | DWARF and ELF inspection with elfutils variants |
| fd | `fd` | Fast file discovery for manifests, source slices, and batch tool input |
| flasm | `flasm` | Flash ActionScript bytecode disassembler and assembler |
| ghidra | `ghidra`, `ghidra-analyzeHeadless` | Full reverse-engineering framework with disassembly, decompilation, SLEIGH, scripting, and batch analysis |
| git | `git` | Version control, history archaeology, blame, patch review, and source-tree grep |
| git-filter-repo | `git-filter-repo` | Rewrites history to evict paths from all commits; destructive and requires a coordinated re-clone, so use once and deliberately |
| git-lfs | `git-lfs` | Large-file storage; tracked patterns become pointer files in the pack, so worktree byte counts overstate clone cost |
| git-sizer | `git-sizer` | Reports repository history dimensions against concern thresholds; distinguishes pack weight from checkout weight |
| global | `global`, `gtags` | GNU Global cross-reference database for durable definition and reference lookup |
| honggfuzz | `honggfuzz` | Feedback-driven fuzzing engine for C/C++ harnesses and parser surfaces |
| iaito | `iaito` | Qt GUI frontend for radare2 |
| ida-free | `ida64` | Free IDA tier for host-side disassembly and cross-checking decompiler output |
| infer | `infer` | Interprocedural analysis for nullness, lifetimes, and concurrency defects |
| jeb-intel | (unknown) | JEB Intel decompiler module for commercial x86 cross-checks |
| jeb-mips | (unknown) | JEB MIPS decompiler module for commercial cross-checks on MIPS firmware |
| joern | `joern` | Code property graph platform for AST, CFG, DDG, and reachability queries |
| justdecompile | (unknown) | Commercial .NET decompiler and inspection GUI |
| keystone | `kstool` | Assembler engine for generating opcode bytes during patch and emulator experiments |
| klee | `klee` | Symbolic execution engine for LLVM bitcode |
| lief | (C++ headers and Python bindings) | Parses and modifies ELF, PE, and Mach-O binaries |
| lizard | (avoid; the Arch lizard package is not the complexity analyzer; use python-lizard) | Name collision guard: use python-lizard or a pip-installed lizard only |
| marc4dasm | `marc4dasm` | MAR/C4 disassembler |
| miasm | (python-site-packages) | Python reverse-engineering framework for disassembly, lifting, and symbolic manipulation |
| nili | `nili` | Binary reversing helper with architecture-dependent support |
| osslsigncode | `osslsigncode` | PE Authenticode signature inspection and signing utility for trust checks |
| pax-utils | `dumpelf`, `lddtree`, `scanelf` | ELF dependency, hardening, interpreter, and loader-path inspection |
| pe-bear | (Windows binary under /usr/share/windows/pe-bear) | PE file structure viewer and editor for Windows binary triage |
| pypcode | (python-site-packages) | Python bindings around Ghidra SLEIGH p-code for custom opcode lifters |
| python-capstone | (python-site-packages) | Python bindings for Capstone in custom RE scripts |
| python-lief | (python-site-packages) | Python bindings for LIEF binary format instrumentation |
| python-lizard | `lizard` | Complexity, function length, nesting, and parameter metrics |
| python2-capstone | (python2-site-packages) | Legacy Python 2 bindings for Capstone disassembly |
| python2-frida-tools,angr-py2,python2-capstone | (python2-site-packages) | Legacy Python 2 tools kept for non-portable work only; prefer the Python 3 packages |
| qiling | (python-site-packages) | Emulation framework for firmware and userspace binary behavior exploration |
| r2ghidra | (radare2-plugin-path) | Ghidra decompiler integration for radare2 |
| radamsa | `radamsa` | General-purpose mutation fuzzer and seed generator |
| radare2 | `r2`, `radare2`, `radiff2` | Scriptable disassembly, binary analysis, diffing, patching, and debugging framework |
| radare2-keystone | (radare2-plugin-path) | Keystone assembler plugin for radare2 |
| radare2-unicorn | (radare2-plugin-path) | Unicorn emulation plugin for radare2 |
| rbasefind | `rbasefind` | Firmware base-address search helper for raw blobs |
| rbkb | `bgrep-rbkb`, `rstrings-rbkb`, `crc32-rbkb` | Miscellaneous reversing and pentest command-line helper collection |
| redasm | `redasm` | Lightweight disassembler GUI for quick binary triage |
| retdec | `retdec-decompiler` | Decompiler and binary-analysis toolkit for native binaries |
| ripgrep | `rg` | Fast literal and regex search across large source trees |
| rizin | `rizin` | Scriptable reverse-engineering framework in the rizin family |
| ropgadget | `ROPgadget` | ROP gadget finder for binary and firmware triage |
| rust-analyzer | `rust-analyzer` | Rust LSP for Rusticl, Naga, and Rust-side graphics tooling |
| rz-cutter | `cutter` | GUI frontend for rizin analysis projects |
| rz-ghidra | (rizin-plugin-path) | Ghidra decompiler integration for rizin |
| sandsifter | `sifter`, `summarize` | CPU instruction-decoder fuzzer for x86 opcode exploration, not a GPU tool |
| scc | `scc` | Fast source tree language inventory and code-count metrics |
| seccomp-tools | `seccomp-tools` | Disassemble and analyze Linux seccomp BPF filters |
| semgrep | `semgrep` | Rule-based source pattern analysis with metavariables and testable rules |
| sg | (avoid; commonly the shadow-utils command; use rg or ag) | Unsafe shortcut guard: sg does not name Silver Searcher |
| smatch | `smatch` | Cross-function C analysis for locking, integers, and error paths |
| sparse | `sparse` | Annotation-aware C checking for endian and address-space defects |
| tokei | `tokei` | Line counts by language across a source tree |
| tree-sitter-cli | `tree-sitter` | AST parsing and structural source queries |
| unicorn | (library, python-site-packages) | CPU emulator framework for lifting, testing, and executing instruction snippets |
| unifuzzer | `unifuzzer` | Closed-source binary fuzzing using Unicorn and libFuzzer-style techniques |
| weggli | `weggli` | C/C++ structural expression search with metavariable capture for bug-pattern mining |
