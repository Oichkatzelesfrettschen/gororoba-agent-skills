# Rocq performance: measure, then change

A change that makes checking faster must leave the verdict rule of
[trust.md](trust.md) intact. The rows below are grouped by whether they
touch trust. Measured means Rocq 9.3.0 on a 12-thread x86-64 host with 62 GB, 2026-11-15.

## Measure first

| Question | Tool |
|---|---|
| Which file is slow | `make TIMED=1` on the generated Makefile; `pretty-timed` sorts files by time |
| Did a change help | `make-pretty-timed-before`, change, `make-pretty-timed-after`, `print-pretty-timed-diff` |
| Which command in a file | `rocq compile -time-file F.log FILE.v`: one line per command with character range and seconds (measured) |
| A flame view of one compile | `rocq compile -profile F.json FILE.v`: Chrome-trace JSON (measured) |
| Which tactic | `Set Ltac Profiling.` ... `Show Ltac Profile.`, or `-profile-ltac` (measured: a call tree with local and total percentages) |
| One command | `Time CMD.` (seconds), `Instructions CMD.` (CPU instructions, far less noisy on a loaded machine) |
| Memory | `rocq compile -m`, or `/usr/bin/time -f '%e s %M kB'` |
| A bound | `Timeout N CMD.`, `timeout N tac`, `Set Default Timeout N.` |

Time on an idle machine, three runs, and report the spread. On a loaded
host `Instructions` is the stable unit.

## Changes that leave trust untouched

- **Parallel build**: `make -j N` on the generated Makefile or `dune
  build -j N`. Each `rocq compile` is one process, so N is bounded by RAM
  and by the longest import chain. Measured on gororoba-math's
  `make rocq` (both Rocq trees, Rocq 9.3.0, one run per cell, 5.8 GB
  peak in every cell):

  | Host | 1 job, wall / user CPU | All cores, wall / user CPU | Gain |
  |---|---|---|---|
  | 4 physical arm64 cores, idle | 2051 s / 1960 s | 4 jobs: 797 s / 2055 s (repeat 802 s) | 2.6 |
  | 4 x86-64 vCPU (2 cores, SMT), idle | 1170 s / 1115 s | 4 jobs: 569 s / 1578 s; 8 jobs: 555 s | 2.1 |
  | 32-thread x86-64 laptop, lightly loaded | 1163 s / 1067 s | 16 jobs: 286 s / 1146 s | 4.1 |

  Two jobs on the 4-core hosts give 1.7 times. Sixteen jobs give only
  4.1 times, so the dependency chain, not the core count, bounds this
  tree; jobs beyond the core count gain 2 percent.
- **flambda**: an OCaml built with `ocaml-option-flambda` (a switch
  created with `--packages=ocaml-variants.5.5.1+options,ocaml-option-flambda`,
  then the same Rocq packages) lowers the user CPU of the same build by
  10 percent at 1 job (1761 s against 1960 s) and at 4 jobs (1850 s
  against 2055 s) on the arm64 host, at 0.25 GB more peak memory and one
  switch build (31 min there). In the kernel-computation loop below it
  leaves `vm_compute` unchanged (72.2 s against 72.5 s) and shortens
  `lazy` by 13 percent and `cbv` by 15 percent. A different compiler
  is a different qualified switch: the verdict of record stays with the
  pinned one.
- **Minor heap**: `OCAMLRUNPARAM=s=128M` lengthens a large compile and
  costs memory. Measured on `rocq/quantum/StiefelWitnessInvertible.v` of
  gororoba-math (89 kB of source) on the idle arm64 host, five runs per
  setting, interleaved: default 52.2 to 53.5 s user at 0.55 GB;
  `s=128M` 54.0 to 54.8 s user at 1.33 GB, so 4 percent more CPU time
  and 2.4 times the memory. The earlier wall times that favored it were
  taken on a loaded host and measured that load.
  It is an environment variable, so it changes no argument vector.
- **Opacity**: end proofs with `Qed`; wrap large automated subproofs in
  `abstract`; a `Defined` proof term is unfolded by every later
  conversion that meets it.
- **Unfolding control**: `Arguments f : simpl never`, `simpl nomatch`,
  `Strategy`, `Opaque` for tactics, and `cbn [f g]` or `lazy [f]` with
  explicit delta lists in place of bare `simpl`.
- **Targeted rewriting**: `rewrite H in h |- *` on named places;
  `setoid_rewrite` and `rewrite` under binders search every subterm and
  resolve `Proper` instances, which dominates on large goals.
- **Typeclass search**: `#[local] Hint Mode C ! - : typeclass_instances.`
  stops resolution on unconstrained arguments; `Typeclasses Opaque`;
  `Set Typeclasses Debug.` shows the search tree.
- **Proof by reflection**: decide a property with a boolean function and
  one `vm_compute`, in place of thousands of tactic steps. The kernel
  re-runs the computation at `Qed`, so the cost is paid twice.
- **Smaller certificates**: a generated proof that enumerates cases as a
  term grows with the case count; a checked boolean certificate grows with
  the witness.
- **Section hygiene**: `Proof using` lets a section lemma close without
  the whole section context.
- **Imports**: loading libraries is the fixed cost of a small file.
  Measured with `-time-file`: `From Stdlib Require Import Lia.` 0.35 s,
  `Reals` 0.44 s, and one line importing eight libraries (`Lia ZArith
  List Lra Reals Ring Field Psatz`) 0.68 s of a 0.69 s file.

## Changes that are development aids, never verdicts

- `make vos` then `make vok` (`-vos`, `-vok`): interfaces first, proofs
  in parallel afterwards. A `.vos` build accepts a false `Qed` proof, so
  the gate still runs the full build.
- Skipping the standalone checker, or `rocq check -admit`/`-norec` on
  slow modules: those modules leave the verdict.
- `Admitted` as a placeholder while developing: it is an axiom until
  replaced.

## Computation machines

| Tactic | Machine | State on this build |
|---|---|---|
| `cbv`, `lazy`, `cbn`, `simpl` | interpreter in the tactic engine | available |
| `vm_compute` | bytecode VM, in the kernel | available |
| `native_compute` | compiled OCaml, in the kernel | disabled at configure time; falls back to `vm_compute` with a warning |

9.2 re-enabled `native_compute` under OCaml 5 for some x86 setups; a
switch built with it holds the opam package `rocq-native` before
`rocq-runtime` is built. Measured on linux/arm64 with OCaml 5.5.1: that
build of `rocq-runtime` 9.3.0 fails at link time (`undefined reference
to _caml_curry2_1` from `kernel/byterun/rocq_values.c`), although the
9.3 change list names ARM64 support. On x86-64 it builds (17 min at 4
jobs) and `rocq c --config` then reads
`COQ_NATIVE_COMPILER_DEFAULT=yes`. Measured on an idle 4-vCPU VM
against the vanilla switch, one run per cell, closing vanilla repeat
within 1 percent: `native_compute` runs the loop below in 14.7 s
against 46.5 s for `vm_compute`, 3.2 times, native compilation
included; gororoba-math's `make rocq`, which calls `vm_compute` and
no `native_compute`, costs 15 percent more user CPU (1289 s against
1115 s at 1 job, 1804 s against 1578 s at 4) and 16 to 18 percent more
wall time, since every module also gets native object files. So the
native switch pays only for a development that moves its heavy
computations to `native_compute`, and it widens the trusted base to
the OCaml native compiler (the `native_compute` row of
[trust.md](trust.md)). For scale, `N.iter 3000000 (fun acc => acc * 3 mod 1000000007) 1` takes
`vm_compute` 46.5 s on the x86-64 VM and 72.5 s on the arm64 host;
`lazy` and `cbv` on a tenth of the steps take 95.9 and 76.2 s, and
161.5 and 101.3 s. The
standalone checker runs with its bytecode machine off by default, so a
development that leans on `vm_compute` casts takes longer in
`rocq check` than in the compile. Measured on the arm64 host with
`rocq check -norec`, two runs per cell:

| Module of gororoba-math `rocq/quantum` | compile | check, default | check, `-bytecode-compiler yes` |
|---|---|---|---|
| `StiefelWitnessInvertible` | 52.5 s | 358 and 360 s (6.8 times) | 24.6 and 24.7 s |
| `CdTowerCanonicalKernels` | 14.1 s | 88.9 and 89.2 s (6.3 times) | 12.3 and 12.5 s |

`-bytecode-compiler yes` makes the checker accept a `vm_compute` cast
through the bytecode machine, as the compile did, so the check stops
being a second route for those conversions; the default re-derives
them by the standard conversion. A check of record keeps the default,
and the flag suits an iteration loop.
