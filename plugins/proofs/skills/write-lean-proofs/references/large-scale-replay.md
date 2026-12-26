# Replaying and cross-checking a large Lean project

Measured on the replay of a 175,187-module Lean 4.33.1 project (the alpo.ge archive, Mathlib 0df444a3) from
2026-11-20 to 2026-11-23, and on gororoba-math at Lean 4.35.0. Sources: the public evidence repository
gororoba-alpoge-replay (`CERTIFICATION.md`, `evidence/`), gororoba-math
`docs/archive/measurements/alpoge-lean-replay.md` and `docs/archive/measurements/external-kernels.md`.

## Build

| Fact | Value | Consequence |
|---|---|---|
| `lake build` of 175,187 modules on a 16-core, 54 GB WSL host | 13 h at 12 jobs; 16 and 24 jobs thrashed the page cache | memory, not cores, sets the job count: pick it from a one-module profile of RSS |
| mapped `.olean` files of the built project | 94.6 GB | every replay host holds them in its page cache or pays the cold-read cost below |
| olean identity across hosts | sorted sha256 list of all `.olean` files, one digest per host | proves every host checked the same bytes; compute it before splitting work |

## Kernel replay at scale

| Fact | Value | Consequence |
|---|---|---|
| `leanchecker MODULE` per target (up to Lean 4.37; 4.38 removed the module mode) | about 123 s per module, 117 s of it walking every `.olean` of the search path before the replay (inference from a profile; on gororoba-math 2.9 of 5.1 s) | one call per module multiplies the walk; at 175k modules it was about 95 % of the cloud spend |
| driver calling `replayFromImports` (copied verbatim from the toolchain's `src/LeanChecker.lean`; `scripts/replay_modules.lean` of this skill) on one named module per process | about 6 s per module, 0.2 to 0.3 GB private memory | the walk is gone; same kernel call |
| calibration of such a driver before it counts | a known-bad module (a `False` theorem under `debug.skipKernelTC`) prints FAIL with "(kernel) declaration type mismatch", a known-good module passes, and it agrees with `leanchecker` on 14 to 40 modules `leanchecker` passed | the driver is a verdict tool, so the gate rule applies |
| module names containing quotes (`HypothesesZ''`) | default `xargs` quote parsing mangled them into a nonexistent module | feed module lists with `xargs -d '\n'` |
| verdict over many hosts | union of PASS names equals the module list, no "(kernel)" text in any per-module stderr, no FAIL for a listed module, one manifest digest; calibrated with six planted defects | a coverage verdict is a script with its own calibration, not a log read |

## Cold page cache on network disks

One importer thread faulting a cold `.olean` set read 0.7 MB/s from a standard persistent disk; 64 parallel `cat`
readers of every file the importer maps (`.olean` with its `.olean.server`, `.olean.private`, `.ir` and `.sig`
companions) read 172 MB/s, and the import then ran from memory. Prewarm before the first import on any cloud disk.

## External kernels (`leanexport`, `con-leche`, `con-ron`, `nanoda_bin`)

| Fact | Value |
|---|---|
| export of a dependency closure | lean4export (tag v4.33.0 built with Lean 4.33.1) of five theorems: 61.6 GB, 1,460,445 declarations, 7,000 s, peak RSS 162.5 GB with the mapped oleans (69.7 GB private) on a 251 GiB host |
| a whole-environment export as a calibration input | declares `sorryAx` and `Lean.trustCompiler`, so a strict checker refuses it at the axiom gate before any type check; calibrate on dependency-closure exports |
| `nanoda_bin` memory and time | 1.3 GB per GB of export (80.4 GB on 61.6 GB), 3,420.6 s on 16 threads |
| `con-leche` memory | 1.1 GB per GB (14.6 GB on 13.3 GB) |
| `con-leche` step budget | exit 3, "internal error: fuel exhausted: whnf loop", on a `decide +kernel` proof of a 131,070-step evaluation, in both `--verified` and `--trusted`; no option raises it; `nanoda_bin` accepts the same closure in 42 s |
| `con-ron` capacity | exit 2, "arena: expr constructor at capacity", on a 13.3 GB export (32-bit term handles) |
| empty export | `nanoda_bin` and `con-leche` both exit 0 on a file with no declaration, so an export gate (exporter exit 0, a final line that parses as JSON, the requested theorems declared) precedes any accept |
| `nanoda_bin` statuses (Lean 4.35.0 bundle) | 0 accept; 1 with "Error: export file declares unpermitted axiom" a rejection, but 1 also on an unreadable export ("Failed to open export file"); 101 a Rust panic, which is a rejection only with a type-checker verdict message ("assertion failed: self.def_eq(", "could not produce a sort/pi", "non-positive occurrence") and a failure otherwise ("declaration not found in infer_const", a panic in `src/parser.rs` or `src/util.rs`); gororoba-math `ci/check_external_kernels.sh`, `nanoda_verdict`, reads it this way |

## Where to run (measured; see also [strategy.md](strategy.md), "Cost of one unit")

| Host | Lean work it carries | Evidence |
|---|---|---|
| x86-64 machine, 16 cores, 32 threads, 54 GB (Linux under WSL) | builds of large projects at 12 jobs; the gororoba-math external-kernel check (110 theorems, 34 modules) in 439 to 586 s at 6.8 to 12.0 GB | measured 2026-11-22 to 2026-11-24 |
| Kaggle CPU session (4 cores, 30 GB) | the full gororoba-math Lean gate in 1,999 s at 15.7 GB | measured 2026-11-23 |
| Azure `Standard_D8as_v6` (8 vCPU, 31 GB, x86_64, Ubuntu 26.04) | the full gororoba-math Lean gate (74 modules) in 779 s at 15.9 GB; `lake exe cache get` 85 s at 1.0 GB; host bootstrap 109 s | measured 2026-11-24 |
| GitHub hosted runner | the Lean gate in about 19 min | measured |
| AWS (spot r8g.2xlarge, 64 GiB, about 0.09 USD/h) | a 32 GiB host covers the gate; an 8 GiB host builds single modules only, with zram before swap; an on-demand vCPU quota or an organization policy can refuse `StartInstances`, so read the account state before planning a run | measured 2026-11-23 and 2026-11-24 |
| GCP highmem VMs (n2d/c2d-highmem-16, c2d-highmem-32 at 251 GiB) | replay shards; the closure export and `nanoda_bin` needed the 251 GiB host | measured 2026-11-20 to 2026-11-23 |
| arm64 machine, 16 GiB | single modules and editing; arm64, so an x86_64 cache or archive does not apply | measured |

Every cloud run is spend: profile one unit first, and whoever pays approves the run.
