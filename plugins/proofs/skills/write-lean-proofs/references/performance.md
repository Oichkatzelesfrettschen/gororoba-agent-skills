# Lean performance: measure, then change

A change that makes elaboration faster must leave the verdict rule of
[trust.md](trust.md) intact. Measured means Lean 4.35.0, Lake 5.0.0,
Mathlib v4.35.0 on a 12-thread x86-64 host with 62 GB, 2026-11-15.

## Limits and their defaults (measured from the option declarations)

| Option | Default | Bounds |
|---|---|---|
| `maxHeartbeats` | 200000 | elaboration work per declaration, counted in thousands of small allocations |
| `synthInstance.maxHeartbeats` | 20000 | one typeclass resolution problem |
| `synthInstance.maxSize` | 128 | instances tried in one resolution |
| `maxRecDepth` | 512 | recursion depth of elaborator and kernel reduction |

Heartbeats count allocations, so a limit is deterministic across machines
where a wall-clock timeout is not. Scope a raise to one declaration:

```lean
set_option maxHeartbeats 400000 in
set_option maxRecDepth 2000 in
theorem range_len : (List.range 50).length = 50 := by decide
```

`set_option maxHeartbeats 0` removes the limit, and with it the signal.

## Measure first

| Question | Tool |
|---|---|
| Which declaration is slow | `lean --profile FILE`, or `set_option profiler true in` with `profiler.threshold` in ms |
| Where inside it | `set_option trace.profiler true in`; `trace.profiler.threshold`; `-Dtrace.profiler.output=FILE` on the command line writes a Firefox-profiler JSON |
| How many heartbeats | Mathlib `#count_heartbeats in` before the declaration |
| Why instance search is slow | `set_option trace.Meta.synthInstance true in`; `#synth` |
| What `simp` tried | `set_option trace.Meta.Tactic.simp.rewrite true in`; `set_option diagnostics true in` counts unfoldings and lemma uses |
| Which imports are unused | `lake shake`; Mathlib `#min_imports in` |
| Build time per module | `lake build` prints each built module's time; `-v` adds the command lines |
| Peak memory | `/usr/bin/time -f '%e s %M kB' lean FILE` |

Measured costs, each one run of `/usr/bin/time -f '%e s %M kB' lean FILE`
on that host (shared with other work), Lean
4.35.0, Mathlib v4.35.0 prebuilt:

| File | Wall | Peak RSS | Condition |
|---|---|---|---|
| `examples/bad/NativeFalse.lean` (core only) | 1.6 s | 0.48 GB | |
| a file importing `Std.Tactic.BVDecide` | 1.0 s | 0.68 GB | |
| `examples/mathlib/Structures.lean` (`Mathlib.Tactic` and ten structure modules) | 43.1 s | 3.46 GB | first read of the Mathlib objects since boot |
| the same file | 16.2 s | 3.44 GB | objects in the page cache |
| a four-line file importing `Mathlib.Tactic` and `Mathlib.Topology.Basic` | 6.5 s | 3.41 GB | page cache warm |

Nearly all of the Mathlib time is loading imports. One measurement
gives 6.76 GB peak for a one-theorem file
that imports all of Mathlib. `#count_heartbeats in` before
`theorem h1 (a b c : ℝ) : a * (b + c) = a * b + a * c := by ring`
reports `Used 90 heartbeats` (one run).

## Changes that leave trust untouched

- **Narrow imports.** Import the modules a file uses, not `Mathlib`.
  Import loading dominates small files, and every importer of a changed
  module rebuilds.
- **Prebuilt Mathlib.** `lake exe cache get` after every change of the
  Mathlib revision.
- **`simp only` in finished proofs.** `simp?` prints the set; the proof
  then does no lemma search and survives new `@[simp]` lemmas.
- **State facts at the level the proof needs.** A lemma over `Ring R`
  resolves fewer instances than one over a concrete tower, and `have`
  with an explicit type stops unification from exploring.
- **Help unification.** Give explicit arguments (`f (a := x)`), type
  ascriptions, and `show` to fix the goal's form before `rw` or `exact`.
- **Keep definitions folded.** `@[irreducible]`, `irreducible_def`
  (Mathlib) and `seal`/`unseal` stop `isDefEq` from unfolding a large
  body; prove the API lemmas first.
- **Split long proofs** into lemmas: each is elaborated and checked
  separately, each gets its own heartbeat budget, and an edit re-runs
  only the lemma it touches in the editor.
- **`decide +kernel`** for a closed decidable goal that exhausts
  `maxRecDepth` in the elaborator: the kernel evaluates with GMP-backed
  `Nat` arithmetic. It adds no axiom (measured).
- **`omega` and `lia` before `grind`**, `grind` before `aesop`: the
  narrower procedure fails faster.
- **Instance priorities and `local instance`** where a diamond or a slow
  path shows in the trace.
- **Threads.** `lean -j N` sets elaboration threads; Lake builds modules
  in parallel, so RAM bounds the useful width.

## Changes that are development aids, never verdicts

- `lake build --old`, which skips dependents of a changed module.
- `sorry` placeholders to reach a later goal.
- `set_option maxHeartbeats 0`, or a raise in `lakefile.toml`
  `leanOptions`, which applies to every module.
- `lean --trust=N` above 0.
- `native_decide`, which is fast because it leaves the kernel; it is an
  axiom, not an optimization.

## Compiler flags

`buildType = "release"`, `moreLeancArgs = ["-O3"]`, `backend` and
`precompileModules` change how Lean code is compiled to executables and
how metaprograms are loaded. `precompileModules` speeds a build that
runs heavy tactics defined in the same package; none of them changes what
the kernel checks or how long it takes. For a library of theorems they
are neutral.

## Kernel replay cost

`lake check` exports and replays the project with all its dependencies,
core included. Measured on a one-theorem project with no dependency:
`lake check` took 287.5 s at 0.61 GB peak and exited 0, printing
`Uses axioms: Classical.choice, propext, Quot.sound`; nearly all of the
time is the replay of Lean's own core library. The same check on the
`native_decide` example took 351 s and exited 1.

For a Mathlib project the replay covers Mathlib, so it is an on-demand
check on a capped job, not part of an every-commit gate.
