# Rocq proof strategy and cost: findings from the gororoba-math trees

Each row carries its evidence class: "measured" with date and host class,
"author's measurement" for a figure taken from a pull-request body and not
re-run, "review finding" for a defect a reviewer found and the check that
catches it. Rocq 9.3.0 throughout.

## Certificates

- A large polynomial or matrix identity is proved as a table of local
  checks, each decided by `vm_compute`, and one induction that lifts the
  local checks to the statement (a memo table keyed by index subset for a
  16 x 16 Pfaffian: one stored value per subset, each checked against its
  first-index expansion over stored values). The checker is fail-closed: a
  lookup verifies the key, and an entry is accepted only with every child.
- State both costs. `vm_compute` compiled that certificate in 104 s at
  0.55 GB (measured, 32-thread x86-64 machine), and `rocq check`
  re-evaluated it by kernel reduction in 2,367 s at 1.1 GB. In the hosted
  gate the kernel re-check of the tree that holds it took 3,008 s of a
  66 min job (measured 2026-11-23, hosted 4-vCPU runner).
- Stage a large `cbv`. A single-stage reduction of 32 tower components
  exhausted 53 GB; the staged form ran in 27 s at 1.07 GB (author's
  measurement).
- A literal table checked once against the function it tabulates keeps the
  later reductions small.
- Check the identity in a computer-algebra system under the repository's
  sign conventions before writing Rocq, and test the tempting stronger
  statement numerically: an exact check took 29 s and a numeric check
  refuted a similarity the first design assumed (author's measurement).

## Statement and placement: the defects reviews found

| Defect (review finding) | Check that catches it |
|---|---|
| A module functor over a class of fields reads as a statement over that class, which the repository places in Lean | Decide placement before writing: the fixed claim and its certificate in Rocq, the class-general statement in Lean, an instance bridge between them |
| A bridge theorem restated an equation and left out membership and independence of the kernel vectors | A bridge states every clause of the certificate it restates; compare clause by clause |
| A bridge header gave the narrowing in the wrong direction | The header names the Lean theorem by path and name and the substituted values, and says which side states less |
| A docstring said "every field" while the module type also requires decidable equality | Read the module type's parameters and axioms into the docstring |
| A proved lemma that nothing uses | Search the tree for each new lemma name before the push |
| A hypothesis over coordinates 1 to 15 with coordinate 0 fixed inside a definition | Read the definition the statement applies to before signing the statement off |

## Cost of the gate and the toolchain

| Unit | Cost | Evidence |
|---|---|---|
| The Rocq gate of the three trees | 66 min: compiles about 14 min, kernel re-check 52 min | measured 2026-11-23, hosted 4-vCPU runner |
| The same gate before the large certificate | 2,170 s | measured 2026-11-23, 8 vCPU x86_64 |
| The opam switch from source | 1,069 s | measured 2026-11-23, 8 vCPU x86_64 |
| An archive of the opam root (761 MB, zstd) | unpacks in 17 s; valid only at the same absolute prefix, since a `.vo` records the md5 of each plugin and the plugin bytes depend on the prefix | measured 2026-11-23 |
| The whole gate at six jobs | 11.9 GB peak | measured earlier, 12-thread host |
| `rocq check` of one `vm_compute` certificate (a memo table of Pfaffians) | 1,902 s at 0.73 GB with the checker's own reduction (`-norec`), 1,946 s recursive; 73 s at 0.31 GB with `-bytecode-compiler yes` (`-norec`), 95 s recursive | measured 2026-11-23, one core of a 32-thread workstation |
| The same gate with `-bytecode-compiler yes` in the checker | gate step 1,142 s and 1,933 s on two runs (the checker step of the tree with the certificate: 209 s against 3,008 s) | measured 2026-11-23, hosted 4-vCPU runner |
| The same gate step on identical sources, two runs | 3,967 s and 6,280 s, both with the switch restored from the cache | measured 2026-11-23, hosted 4-vCPU runner |

### Where the gate runs

| Host | Rocq work it carries | Evidence |
|---|---|---|
| GitHub hosted runner (4 vCPU) | the gate, 47 to 66 min and up to half again on the same work | measured 2026-11-23 |
| x86_64 host with 8 vCPU and 32 GiB or more | the gate in 2,170 s; the switch from source in 1,069 s | measured 2026-11-23 |
| Azure `Standard_D8as_v6` (8 vCPU, 31 GB, x86_64) | the switch from an empty opam root in 1,053 s at 2.0 GB; `make rocq` of the three gororoba-math trees in 532 to 537 s at 13.9 GB; the gate in 1,101 s with `ROCQ_CHECK_VM=1` and 4,629 s with the default checker (the difference is one `vm_compute` certificate), both at 13.9 GB; `rocq check -bytecode-compiler yes` of the 72 `rocq/quantum` modules in 274 s as one process and 135 s as four `-norec` processes | measured 2026-11-24 |
| AWS 8 GiB host (`m7i-flex.large`) | single files only; the full gate swaps | measured 2026-11-23 |
| arm64 host (Graviton, Apple M1) | the gate after a switch built on that host: an opam archive built on x86_64 is tied to that architecture and to its absolute prefix | measured 2026-11-23 |

A cloud run is spend: time one file first and record the approval of whoever pays for it.

Rules these support:

- `rocq check` reduces a `vm_compute` step with its own lazy machine unless it is given
  `-bytecode-compiler yes` (`rocq check --help`, 9.3.0). With the option the re-check rests on the bytecode
  machine for those conversions, the code the compiler ran, so it is no longer independent of that machine;
  gororoba-math uses it on push and dispatch runs and keeps the default in the nightly run. A check in that mode is a push or
  dispatch-tier check, reported under that name and never as rule 3 of the skill; state which mode a reported
  re-check used.
- A hosted runner varies by half again on the same work; compare timings on one host, or report the range.
- Two builds of the same sources on one host gave 450 `.vo` files of which 8 differ in bytes (four of
  `rocq/open/theories`, two of `rocq/open/verified`, `CdTowerG2Derivations` and `CdTowerG2DerivationSpan`;
  measured 2026-11-24, Rocq 9.3.0), so a verdict cache keyed on `.vo` bytes misses those files; key it on the
  source closure instead.
- A cache key that hashes the workflow file rebuilds the toolchain on every edit of a trigger or a comment
  (about 26 to 40 minutes for the opam switch); key on the inputs of the toolchain and a hand-raised token.
- A generated makefile decides staleness by modification time. A gate that
  builds from a `git archive` export gives every source a new time, so a
  restored object tree is either rebuilt whole or trusted wrongly; copy in
  only the sources whose bytes differ.
- The warning ratchet reads build logs, so an incremental compile cannot
  feed it.
- A pull request merges on the quick tier of gororoba-math's guide; the full Rocq gate ran 31 to 102 minutes hosted
  (six push runs of 2026-11-27) and runs on a push to `main`, nightly and on dispatch. Batch the
  review record, the tally sentence and the fixes into one push (made under the authorization
  `land-changes-through-pr` of the orchestration plugin states), and run the
  claims-ledger check, which takes seconds, before it.
- A pull request that moves a ledger row also moves the tally sentence of
  the claims README (a stale tally reached a pull-request head once).
