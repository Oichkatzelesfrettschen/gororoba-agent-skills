# Lean proof strategy and cost: findings from the gororoba-math library

Each row carries its evidence class. "Measured" names the date and the host
class; "review finding" is a defect a reviewer found in a pull request of
2026-11-22 or 23 and the check that would have caught it; "unmeasured" is a
strategy nobody has timed here. Lean 4.35.0, Mathlib v4.35.0 throughout, but
where a row names 4.38.0-rc2.

## Statement before proof: the defects reviews found

| Defect (review finding) | Check that catches it |
|---|---|
| A hypothesis the proof does not need (regularity of 2, removed by polarizing the identity) | After the proof closes, delete each hypothesis in turn and rebuild; keep the ones whose removal fails |
| A ledger row read `proved` while the theorem states an identity about a definition and the source claims a reading of data | Write the claim sentence of the source beside the theorem's type; the row is `proved` only when the listed declarations state the whole claim at its generality, else `partial` with the open part named |
| A count over ordered pairs cited for a source count over pairs `i < j` (342 against 171) | State the counting convention in the docstring; the halving is a theorem of its own or the row says "corresponds" |
| A definition that mirrors a function of another repository without a comparison | Name the function in the docstring and add the comparison script that rejects a mutated reference |
| Helper lemmas exported into a shared namespace (26 public declarations used in one file) | `private` on every helper; count `rg -c` uses outside the file before leaving one public |
| A helper that specializes a lemma the library already holds | Search the library for the conclusion's shape (`rg` on the head symbol and `_iff`) before `exact?` on Mathlib |
| A theorem's docstring promises a reading the type does not give (an estimator "equals zero" read as "the map has no kernel") | `#check` the statement with implicits shown and restate it in one plain sentence; a reviewer compares that sentence with the docstring |

## Generality and instances

- Prove at every level and every ring first, then obtain the fixed-level
  value as an instance. Where a general proof needs one base value, take it
  by `decide +kernel` at the smallest level and carry it by a recurrence
  (measured: a count at level 3 by kernel evaluation, levels 4 to 7 by a
  proved recurrence).
- Keep one evaluation that is independent of the general proof: `decide
  +kernel` on the same quantity at one higher level (measured: a count over
  the 1,024 ordered pairs of level 5 evaluates directly). It tests the
  definition, which the recurrence cannot.
- A count over `Fin (2 ^ (k + 1))` splits by the top bit through one
  `Equiv` to `Bool x Fin (2 ^ k)`, stated once and reused; the four
  top-bit cases then sum (review finding: the equivalence was assemblable
  from one the library held).
- A statement over a class of fields or rings belongs in Lean even when its
  proof evaluates a certificate; the certificate then lives in Rocq and a
  bridge joins them (hosted review finding on a Rocq module functor).

## Cost of one unit (measure before any batch)

| Unit | Cost | Evidence |
|---|---|---|
| One module through `scripts/replay_modules.lean`, Mathlib loaded | 6.8 s, 2.6 GB | measured 2026-12-25, Lean 4.38.0-rc2, workstation |
| One `lake env leanchecker MODULE` call (up to Lean 4.37), idle host | 5.1 s, of which 2.9 s is spent before any replay: 0.8 s in `lake env`, 1.9 s walking 14,197 `.olean` files of the search path (3.25 million failing `readlink` calls); system share 0.57 | measured 2026-11-23, 2 vCPU x86_64 |
| The replay step of the gate, 60 modules | 614 s of an 18.5 min job (build 270 s, axiom audit with fixtures 76 s, setup 115 s) | measured 2026-11-23, hosted 4-vCPU runner |
| The same gate | 644 s (replay 520 s) on 8 vCPU; 1,621 to 1,999 s and 15.7 GB peak on a 4-core notebook session | measured 2026-11-23 |
| The largest module of the library (a `decide`-heavy Clifford file) | 219 s of the 270 s build; 7.1 GB anonymous plus 2.3 GB file-backed memory | measured 2026-11-23 |
| That module on an 8 GiB host | 567 s with zram (zstd) as first swap; unfinished after 2,247 s on disk swap | measured 2026-11-23 |
| Restore of a `.lake/build` archive (54 MB, zstd) | 40 s, no module recompiled: Lake's traces are content hashes, so the restored objects stay valid for the same toolchain, manifest and sources | measured 2026-11-23, 2 vCPU |
| Cold-cache import of a large environment from a slow disk | one faulting thread read 0.7 MB/s; 64 parallel readers of every file the importer maps read 172 MB/s, and the companions `.olean.server`, `.olean.private`, `.ir` and `.sig` count among them | measured 2026-11-23, 32-vCPU cloud host, network disk |

Rules these support:

- Time one unit against a no-op unit before a batch, and launch only when
  the useful share dominates. A per-call cost that the work does not cause
  (the search-path walk) multiplies by the number of calls.
- One module that dominates the build sets the wall time whatever the core
  count; splitting it is unmeasured here.
- A host with less RAM than the largest module's footprint needs compressed
  swap before the build, and the footprint is read as anonymous memory plus
  mapped files, since RSS counts shared Mathlib pages.
- Prewarm the page cache in parallel before a cold import on a network disk.

## Working with a remote builder and with workers

- The checkout that edits and the host that builds can differ. A worker
  edits in its own worktree with its own `build/` and builds one module at
  a time over ssh; the parent runs the verdict rule on the pushed head
  (measured arrangement: two workers, one module each, one shared 8 GiB
  builder).
- A merge of two worker branches meets in the root import file. Search the
  merge for conflict markers, the three-way base marker included, before the
  push (a marker reached a pushed commit once).
- A push to a pull request (made under the authorization `land-changes-through-pr` of the orchestration plugin
  states) cancels and restarts its gate. Batch the record,
  the tally and the fixes into one push, and run the seconds-long ledger
  check locally first.
