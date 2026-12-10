# Parallelism, memory and hosts

## Before scaling

Time one unit and one no-op unit; if the no-op costs most of the unit, fix the overhead first. Read CPU seconds
beside wall seconds: user time equal to wall time on a many-core host means the pool did not start.

## Process pool (gororoba-quantum `parallel.ordered_map`)

- Spawn start method, order-preserving, so the pooled run returns what the serial loop returns.
- Each worker starts with one BLAS and OpenMP thread; a value the caller exported wins, so export none.
- `MIN_PARALLEL_ITEMS` is 64: pass `min_items=1` when each item takes seconds.
- `GOROROBA_WORKERS=N` caps the pool; size it by per-worker memory.
- I/O-bound and subprocess-bound work uses a thread pool with the tool's own thread variable set to one.
- A simulator with its own OpenMP parallelism is not wrapped in a second pool.

## Memory

- A driver sets no `RLIMIT_AS`; a child solver inherits it and exits with "no more memory" far below the real
  limit. `RLIMIT_RSS` limits nothing on Linux.
- On the machine an interactive session shares: a heavy job that is allowed there at all runs alone in its own scope,
  `systemd-run --user --scope -p MemoryMax=NG -p MemorySwapMax=0 CMD`, unbuffered, on a small slice first; at
  about 90 percent memory and swap the out-of-memory daemon kills the whole session.
- On a dedicated compute host: no per-job `MemoryMax` is needed; plan concurrent jobs inside a stated budget for the host
  (one measured setup used 0.84 of GPU memory plus 0.82 of RAM).
- GPU jobs take one lock file per card with `flock` (a path of your choosing, the same for every job), without `--verbose`, whose report on standard output once ended a
  413-page run in a JSON reader.
- Managed GPU memory hides the host's pages from the resident set and from the cgroup: bound it with a byte ceiling
  and a floor on `MemAvailable`.

## Hosts

Decide where jobs may run before the first run. The machine of the interactive session takes edits, git and light reads. A
computation goes to a compute host assigned for it, as a script copied in plain text and run there, in a worktree at the pushed
commit; results return by copy with sha256 compared on both sides. A shared host is claimed through its lease
before use, and a virtual machine stays up until its outputs are pulled and verified.

## Long runs

- The deadline comes from a measured rate with a stated factor; the entry is written before the launch with its
  decisive outcome and its falsifier.
- Checkpoints are keyed by content (input digest, parameters, tool version); failures are never cached.
- Float shards merge only between hosts with equal CPU-dispatch fingerprints.
- Read the kernel log before blaming a cap: one "4 GiB cap" was an inherited address-space limit, another kill
  was the host's out-of-memory killer.
