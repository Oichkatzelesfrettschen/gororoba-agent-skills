# Tool inventory: debuggers, tracers, profilers, capture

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
| amduprof | (avoid; AMD CPU profiler; use perf or likwid-perfctr or sysprof-cli) | Host-side AMD CPU profiling that the listed profilers already cover |
| apitrace | `apitrace`, `eglretrace`, `glretrace` | Captures and replays OpenGL and EGL API traces |
| bcc-tools | `execsnoop`, `opensnoop` | Individual eBPF tracing and observability helper scripts |
| bpftrace | `bpftrace` | eBPF one-liners for kernel and runtime tracing without rebuilding |
| clang,compiler-rt | (compiler instrumentation) | Sanitizer modes (asan and msan) that clang provides through compiler-rt runtime libraries |
| dynamorio | `drrun` | Dynamic binary instrumentation for coverage, instruction tracing, and runtime analysis |
| gdb | `gdb` | Native process and core-file debugger for crash RCA and register inspection |
| gdbgui | `gdbgui` | Browser frontend for GDB over remote lab links |
| gef | (gdb-init, python-site-packages) | GDB extension for context panes, heap/process inspection, and crash triage |
| gfxreconstruct | `gfxrecon`, `gfxrecon-capture`, `gfxrecon-replay` | Vulkan capture and replay for regression reproduction |
| gprof2dot | `gprof2dot` | Converts profiler output into Graphviz call graphs |
| heaptrack | `heaptrack` | Allocator tracing and heap growth analysis, often lighter than full Valgrind |
| hotspot | `hotspot` | Perf-data viewer and flamegraph companion |
| hyperfine | `hyperfine` | Statistical command benchmarking with warmup control; used for build-time A/B measurement |
| kernelshark | `kernelshark` | GUI viewer for ftrace and trace-cmd data |
| likwid | `likwid-perfctr`, `likwid-topology` | CPU topology and hardware performance-counter tooling for host characterization |
| lldb | `lldb` | LLVM debugger for C/C++ processes and cores |
| ltrace | `ltrace` | Dynamic library call tracing for ABI and dispatch-path reconnaissance |
| lttng-tools-generic-kernel | `lttng` | LTTng userspace CLI for low-overhead trace sessions on generic kernels |
| pe-sieve | (Windows binary under /usr/share/windows/pe-sieve) | Scans process memory for injected or replaced PE images and shellcode |
| perf | `perf` | Linux performance counters, sampling profiler, trace capture, and flamegraph input |
| perfetto | `perfetto`, `traced`, `tracebox` | Trace capture, processing, and analysis |
| pin | `pin` | Intel Pin dynamic binary instrumentation |
| pintool2 | (unknown) | Legacy Pin helper |
| preeny | (LD_PRELOAD shims under /usr/share/preeny) | LD_PRELOAD helpers for fuzzing harnesses and dynamic instrumentation setup |
| pwndbg | (gdb-auto-load, python-site-packages) | GDB extension for crash context, registers, and heap inspection |
| python-frida | (python-site-packages) | Python bindings for Frida dynamic instrumentation of userspace code paths |
| python-frida-tools | `frida` | Frida CLI for process attachment and dynamic instrumentation |
| python-ptrace | (python-site-packages) | Scriptable ptrace for custom syscall, crash, and dispatch tracing |
| renderdoc | `qrenderdoc`, `renderdoccmd` | OpenGL and Vulkan frame capture and debugging |
| rr | `rr` | Record/replay debugger for deterministic userspace crash reproduction |
| strace | `strace` | System-call tracing for loader, ioctl, filesystem, Vulkan, and OpenGL process triage |
| sysprof | `sysprof`, `sysprof-cli` | CPU scheduling and userspace performance profiling |
| systemtap | `stap` | Dynamic instrumentation using SystemTap scripts where supported |
| trace-cmd | `trace-cmd` | ftrace recording and inspection for sched, DRM, GPU, and kernel events |
| uftrace | `uftrace` | Function graph tracing and timing for userspace call-flow validation |
| valgrind | `callgrind_annotate`, `valgrind` | Dynamic memory checking, instrumentation, and callgrind annotation |
| vulkan-validation-layers | (VK_LAYER_KHRONOS_validation library) | Vulkan validation layer package for API misuse detection |
