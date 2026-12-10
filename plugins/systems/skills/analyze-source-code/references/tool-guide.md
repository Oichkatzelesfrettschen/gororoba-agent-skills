# Tool Guide

This guide distills local man pages, `--help` output, installed package paths,
and project docs into one routing reference.  Re-check `tool --help`,
`man tool`, or package files when exact flags matter.

## Source Map, Metrics, And Syntax

| Tool | Use | Starter | Notes |
|---|---|---|---|
| `ripgrep` / `rg` | fast lexical search | `/usr/bin/rg -n --fixed-strings NAME path/` | Prefer over grep. Use `rg --files` for file discovery. Codex shells can shadow `rg` with a vendor path; use `/usr/bin/rg` when package ownership matters. |
| `git grep` / `git-grep` | search tracked content exactly as Git sees it | `git grep -n NAME -- path/` | Good for branch comparisons and avoiding ignored build output. |
| `lizard` | cyclomatic complexity and function length | `lizard src/file.c` | Use before invasive edits to size risk and review blast radius. |
| `scc` | code size by language | `scc . --exclude-dir build` | Counts scale; not a quality oracle. |
| `ctags` | symbol tag index | `ctags -R --languages=C,C++ -f TAGS src include` | Pair with `readtags` or editor tooling. |
| GNU Global / `gtags` | durable C cross-reference DB | `gtags; global -x SYMBOL; global -rx SYMBOL` | Build from repo root.  Avoid absolute file lists outside `GTAGSROOT`. |
| `cflow` | static C call tree | `cflow --depth=3 --main=FUNC file.c` | Useful when clangd call hierarchy is unavailable; not a full C++ model. |
| `clangd` | LSP references, hover, call hierarchy | use editor/MCP LSP request with `compile_commands.json` | Trust it only after confirming it loaded the intended compile DB. |
| `tree-sitter-cli` | parse/query syntax trees | `tree-sitter parse file.c`; `tree-sitter query query.scm file.c` | Best for grammar-level shapes; needs language grammar setup. |
| `ast-grep` | structural grep and rewrite | `ast-grep -p 'if ($X) { $Y }' -l c src/` | Fast syntax-aware search.  Use rule YAML for repeatable checks. |
| `weggli` | C/C++ semantic pattern search | `weggli 'func($X, _)' src/` | Good for API misuse shapes in C/C++. It may be a locally built package or a user-local install. Record `command -v` and ownership. |
| `comby` | structural search/replace across languages | `comby 'old(:[x])' 'new(:[x])' . -matcher .c` | Useful for balanced delimiters and mechanical rewrites. |
| `duckdb` | query large TSV/CSV/Parquet evidence sets | `duckdb -c "select count(*) from read_csv_auto('file.tsv', delim='\\t')"` | Use when TSV joins or group-bys outgrow shell pipelines. |
| `in-toto` | provenance link metadata for reproducible steps | `in-toto-run -n step --products out.tsv -- command args`; `in-toto-verify --help` | Use for high-value retained evidence chains when command provenance matters. Commands are `in-toto-run` and `in-toto-verify`; no bare `in-toto` command exists. |

## Static Analysis And Semantic Patching

| Tool | Use | Starter | Notes |
|---|---|---|---|
| `cppcheck` | portable C/C++ defect scan | `cppcheck --enable=warning,style,performance --project=compile_commands.json` | Keep suppressions explicit and repo-local. |
| `clang-tidy` | compiler-aware C/C++ checks | `clang-tidy file.c -p build --checks='bugprone-*,clang-analyzer-*'` | Needs the real compile DB; many findings are convention-dependent. |
| `scan-build` | Clang Static Analyzer wrapper | `scan-build -o scan-build-out ninja -C build target` | Use around a real build command, not loose files. |
| `sparse` | Linux-style C type/address-space checks | `sparse -Wbitwise -Wcontext file.c` | Strong for kernel-ish annotations; useful only when annotations exist. |
| `smatch` | C bug finder with kernel heritage | `smatch file.c` or repo wrapper | Installed as `/usr/bin/smatch`; pair with project build flags when possible. |
| `infer` | interprocedural static analysis | `infer run -- make -j$(nproc)` | Run around a build; review captured compile commands before trusting gaps. |
| `codeql` | custom CodeQL DB and query analysis | `codeql database create db --language=c-cpp --command='ninja -C build'` | Heavyweight.  Use for dataflow/security claims and retained query results. |
| `semgrep` | semantic pattern rules | `semgrep --config rule.yaml src/` | Good for policy and pattern rules; keep no-network rules for repo gates. |
| Coccinelle / `spatch` | semantic patching for C | `/usr/bin/spatch --sp-file rule.cocci --dir src --in-place` | `spatch` is the Coccinelle executable (Arch package `coccinelle-bin`); man page `spatch(1)`. |
| `joern` | code property graph and dataflow | `joern-parse src`; `joern-scan` | Where a package owns launcher shims (`/usr/bin/joern`, `/usr/bin/joern-parse`, `/usr/bin/joern-scan`), use them. Fall back to `/opt/joern/joern-cli/bin` only after recording the path. |
| Check | C unit test framework | `pkg-config --cflags --libs check`; compile test binary | The package exposes no `check` command; treat it as a library, not an analyzer. |

## Binary, ABI, And Reverse Engineering

| Tool | Use | Starter | Notes |
|---|---|---|---|
| `readelf` | ELF headers, dynamic deps, sections | `readelf -h -d -sW binary` | Prefer for ELF metadata because it does not disassemble. |
| `nm` | symbols | `nm -an binary`; `nm -D binary` | Use `-D` for dynamic symbols; stripped binaries may need DWARF elsewhere. |
| `objdump` | disassembly and section dumps | `objdump -drwC binary` | Use with build IDs and exact binary path in reports. |
| `addr2line` | address to source line | `addr2line -e binary -fip 0xADDR` | Verify module base and ASLR offset before symbolizing crashes. |
| `gdb` | debugger and backtraces | `gdb --args binary args`; `bt full`; `info sharedlibrary` | Prove the loaded object before attributing a crash. |
| `strace` | syscall/file/socket trace | `strace -f -o trace.log command args` | Great for loader paths, missing files, permissions, ioctls. |
| `ltrace` | dynamic library call trace | `ltrace -f -o ltrace.log command args` | Less reliable on modern optimized/stripped binaries; use as a lead. |
| radare2 / `r2` | CLI RE and inspection | `r2 -A binary`; `r2 -qc 'aaa; afl' binary` | Use when you need interactive RE or scriptable analysis. |
| `radiff2` | binary diffing | `radiff2 -A old.bin new.bin` | Good for quick function/block differences. |
| Rizin | radare2-family RE | `rizin -A binary`; `rz-bin -Ij binary` | `rz-bin -j` gives JSON-friendly binary metadata. |
| Ghidra headless | CLI RE and decompiler project import | `ghidra-analyzeHeadless projdir proj -import binary -overwrite -log log.txt -scriptlog script.log` | Use headless first for evidence.  Bare `analyzeHeadless` may not be on `PATH`; `/usr/bin/ghidra` is the GUI wrapper and `/usr/bin/ghidra-analyzeHeadless` resolves to `/opt/ghidra/support/analyzeHeadless` when packaged that way.  `projdir` is the parent directory and `proj` creates or reuses `projdir/proj.gpr` plus its repository directory. |
| LIEF | binary format library | `python3 -c 'import lief; print(lief.parse("binary"))'` | Installed as C++ headers and Python module, not a simple CLI. |
| `binwalk` | firmware/container carving | `binwalk -Me image.bin` | Treat extracted files as untrusted; keep hashes. |
| Intel XED | x86 decoder cross-check | `intel-xed -64 -d 90`; `intel-xed -64 -ir bytes.bin` | Launcher is `/usr/bin/intel-xed`; do not confuse it with unrelated `xed` editor packages. Use as a decoder falsifier, not as AMD opcode authority. |
| libdisasm | x86 disassembly cross-check | `x86dis -s intel -f bytes.bin -e 0` | Package name is `libdisasm`; command name is `x86dis`.  Install it from the distribution's package source when missing, with the operator's approval, and record the package source. |
| udis86 | x86 disassembly cross-check | `udcli -32 -intel -o 0xADDR -c COUNT file.bin` | Package name is `udis86`; command name is `udcli`. |
| Zydis | x86 disassembly cross-check | `ZydisDisasm -32 file.bin` | Package name is `zydis`; commands are `ZydisDisasm` and `ZydisInfo`. |
| Capstone | multi-arch decoder cross-check | `cstool x32 '8b 40 64' 0xADDR` | Package name is `capstone`; command name is `cstool`. |
| distorm | x86/AMD64 decoder cross-check | `python -m distorm3 --b32 file.bin 0xADDR` | Arch package `distorm` is library-only; package `python-distorm` exposes the Python module CLI. |
| RetDec | PE metadata and decompiler cross-check | `retdec-fileinfo binary`; `retdec-decompiler binary` | Package `retdec` exposes several commands; prefer metadata first because full decompilation is slow. |
| Vivisect | static binary inspection | `vivbin binary` | Package name is `vivisect`; command name is `vivbin`. |
| `llvm-exegesis` | LLVM opcode/form and timing harness | `llvm-exegesis --mode=latency --opcode-name=ADD64rr` | Launch path may be an unowned wrapper resolving to package-owned `/opt/rocm/lib/llvm/bin/llvm-exegesis`. Record both paths and skip measurements unless the run has a bounded timing plan. |
| Chipsec | platform security inspection | `chipsec-main --help`; `chipsec-util --help` | Launchers are `chipsec-main` and `chipsec-util` in the BlackArch and AUR packaging (`chipsec_main`, `chipsec_util` upstream). It reads and writes chipset registers: run it only under the gate of `test-hardware-safely`, and never on a board outside its supported platforms. |
| `python-ptrace` | Python ptrace control | `python3 -c 'import ptrace'` | Use for custom Linux tracing when `strace`/`gdb` are too blunt. |
| Frida / `python-frida-tools` | dynamic instrumentation | `frida-ps`; `frida-trace -f binary -i 'symbol*'` | Needs the Python module and the CLI tools; record target PID/process. |
| `chiasm-shell` | small x86 RE shell | `chiasm-shell --help` | BlackArch route; use as a demand decoder or RE cross-check after recording command ownership. |
| `elidecode` | compact binary/decode helper | `elidecode --help` | BlackArch route; use only when it answers a concrete decode question. |
| Metasm | Ruby assembler/disassembler library | `ruby -rmetasm -e 'puts Metasm::VERSION'` | AUR `ruby-metasm`; the gem loads as a library and installs no `metasm` command. |
| `bloaty` | binary size attribution | `bloaty binary`; `bloaty -d symbols,sections binary` | Use for object/package size deltas, not ISA support claims. |

## Tracing, Profiling, And Timelines

A starter that needs `sudo` or traces the kernel runs with the operator's approval for that host and run.

| Tool | Use | Starter | Notes |
|---|---|---|---|
| `bpftrace` | ad hoc eBPF probes | `sudo bpftrace -e 'tracepoint:syscalls:sys_enter_openat { @[comm] = count(); }'` | Needs kernel support and privilege; state probe and stop condition. |
| BCC tools / `bcc-tools` | focused eBPF scripts | `sudo opensnoop -p PID`; `sudo execsnoop` | Package is `bcc-libbpf-tools`; tools are individual `/usr/bin/*snoop`, `*stat`, `*top` commands. |
| `trace-cmd` | ftrace capture/report | `sudo trace-cmd record -e sched_switch -e sched_wakeup command`; `trace-cmd report` | Many local man/html docs exist under `trace-cmd-*`. |
| LTTng tools | kernel/user trace sessions | `lttng create s; lttng enable-event -k sched_switch; lttng start` | Package is `lttng-tools-generic-kernel`; remember `lttng stop; lttng destroy`. |
| SystemTap / `stap` | scripted kernel/user probes | `sudo stap -e 'probe begin { println("start"); exit() }'` | Requires matching debug/kernel support; heavier than bpftrace. |
| Perfetto | system trace capture and timeline | `perfetto -c config.pbtx -o trace.pftrace` | Best when a timeline across subsystems matters. |
| Sysprof | Linux profiler and capture UI/CLI | `sysprof-cli --use-trace-fd -- command` | Useful for desktop/user-space performance captures. |
| `heaptrack` | heap allocation profiler | `heaptrack command args`; `heaptrack_print heaptrack.*.gz` | Use for allocation growth and hot allocation stacks. |
| Hotspot with Valgrind | visual callgrind inspection | `valgrind --tool=callgrind --callgrind-out-file=callgrind.out command`; `hotspot callgrind.out` | Hotspot is the viewer; Valgrind produces callgrind data. |

### Recipes

A system trace across scheduling and power. `perfetto` needs `-o` (or `--upload`); the `gpu/*` ftrace group exists
only when the GPU driver exports it.

```sh
perfetto --txt -c - -o trace.pftrace <<'EOF'
buffers { size_kb: 63488 fill_policy: RING_BUFFER }
data_sources { config { name: "linux.ftrace" ftrace_config {
  ftrace_events: "sched/*" ftrace_events: "power/*" } } }
duration_ms: 10000
EOF
```

A before-and-after comparison. At `perf_event_paranoid` 2 the kernel admits user-space profiling of the user's own
processes and denies kernel profiling (`Documentation/admin-guide/perf-security.rst`), so `perf record -g` fails to open
its event there: `-g` asks for kernel call chains. `--user-callchains` keeps the user-space stacks (measured 2026-12-09,
perf 7.3.7: `-g` failed, `-g --user-callchains` recorded and folded).

```sh
perf stat -r 5 -o base.stat ./bench_base; perf stat -r 5 -o new.stat ./bench_new
perf record -g --user-callchains -o base.data ./bench_base
perf record -g --user-callchains -o new.data ./bench_new
# stackcollapse-perf.pl prefixes each stack with the command name; normalize it so difffolded.pl matches the stacks
perf script -i base.data | stackcollapse-perf.pl | sed 's/^[^;]*;/bench;/' > base.folded
perf script -i new.data | stackcollapse-perf.pl | sed 's/^[^;]*;/bench;/' > new.folded
difffolded.pl base.folded new.folded | flamegraph.pl > diff.svg   # red grew, blue shrank
```

A heap flame graph. `heaptrack_print -F` writes the stack file to the named path, so nothing pipes from
`heaptrack_print` into `flamegraph.pl`; `--flamegraph-cost-type` picks allocations (default), temporary, leaked or peak.

```sh
heaptrack ./program
heaptrack_print FILE -F stacks.txt   # FILE: the data file heaptrack names on exit
flamegraph.pl --title "heaptrack: allocations" --colors mem --countname allocations < stacks.txt > heap.svg
```

## Network And Link Inspection

| Tool | Use | Starter | Notes |
|---|---|---|---|
| `nicstat` | network interface utilization | `nicstat 1 5` | Use with `ethtool` and driver evidence for Ethernet work. |
| LLDP / `lldpctl` | link neighbor inventory | `lldpctl`; start the `lldpd` service, which transmits on the link, only with the operator's approval | Use only as network topology evidence; it does not prove PHY capability. |

## Fuzzing And Mutation

| Tool | Use | Starter | Notes |
|---|---|---|---|
| AFL++ | coverage-guided fuzzing | `afl-clang-fast -g -O1 target.c -o target`; `afl-fuzz -i seeds -o findings -- ./target @@` | Needs an oracle and minimized harness. |
| honggfuzz | coverage-guided fuzzing | `honggfuzz -i seeds -o findings -- ./target ___FILE___` | Good alternative when AFL instrumentation is awkward. |
| radamsa | input mutation | `radamsa seed.bin -o mutated.bin` | Use for quick mutation smoke tests; not coverage-guided. |

## Manual Source Notes

- Man pages exist for `ctags`, `cflow`, `sparse`, `spatch`,
  GNU Global, radare2/radiff2, binutils, `bpftrace`, `trace-cmd`, LTTng,
  SystemTap, AFL++, `gdb`, `strace`, `ltrace`, `radamsa`, Rizin, `cppcheck`,
  `rg`, `git`, `scan-build`, and Valgrind.
- On an Arch Linux host, package ownership placed `/usr/bin/spatch` in `coccinelle-bin`, and confirmed
  `/usr/bin/smatch`, `/usr/bin/sparse`, `/usr/bin/codeql`, `/usr/bin/infer`,
  `/usr/bin/perfetto`, `/usr/bin/bpftrace`, `/usr/bin/trace-cmd`,
  `/usr/bin/lttng`, `/usr/bin/stap`, `/usr/bin/sysprof`, `/usr/bin/honggfuzz`,
  `/usr/bin/afl-fuzz`, `/usr/bin/ghidra`, `/usr/bin/rizin`,
  `/usr/bin/heaptrack`, `/usr/bin/hotspot`, `/usr/bin/intel-xed`,
  `/usr/bin/chipsec-main`, `/usr/bin/chipsec-util`, `/usr/bin/clang-22`,
  `/usr/bin/cpuid2cpuflags`, and `/usr/bin/likwid-topology` where installed.
- Ghidra automation uses `ghidra-analyzeHeadless` when the package exposes it,
  otherwise `/opt/ghidra/support/analyzeHeadless`.  The first two arguments are
  project parent directory and project name.  `-import` creates or updates the
  project; `-process` works on files already inside it.  Do not use both modes
  in one command.  Use `-process <file> -noanalysis` for deterministic
  postscript-only crash-window reports after import.  Retain stdout, `-log`,
  `-scriptlog`, project path, and input binary hash.
- Binary RE packages often expose commands with different names.  Examples
  from Arch Linux are `libdisasm` -> `x86dis`, `udis86` -> `udcli`, `zydis` ->
  `ZydisDisasm`/`ZydisInfo`, `capstone` -> `cstool`, `python-distorm` ->
  `python -m distorm3`, `vivisect` -> `vivbin`, and `ghidra` ->
  `ghidra-analyzeHeadless`.
- Use broad search terms in the package manager (`pacman -Ss disassem` or an AUR helper's
  search on Arch, `apt search`, `dnf search` or `brew search` elsewhere) before assuming a decoder is absent.  Search all configured repositories and record
  whether a result came from an official repository, a third-party repository such as
  BlackArch, or the AUR.
- Re-run `command -v`, `tool --version`, `man -w tool`, and the package manager's owner query (`pacman -Qo PATH`, `dpkg -S PATH`, `rpm -qf PATH`)
  before installing, documenting a path, or committing a wrapper.
