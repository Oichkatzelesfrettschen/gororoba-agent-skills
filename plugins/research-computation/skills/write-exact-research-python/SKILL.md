---
name: write-exact-research-python
description: Research Python for mathematics, physics and quantum computations whose results must be exact, reproducible and checkable - the choice of arithmetic (int and Fraction, python-flint, SymPy rings, NumPy and SciPy floats, Singular and msolve), the record script (pure item functions, require, validate before write, --out, --check and --self-test, byte-stable JSON), controls that can fail, predictions before a run, process pools and thread caps, memory limits and host choice, seeds and float-bit hazards. Use when writing, reviewing or speeding up a script that computes a rank, a kernel, a spectrum, an identity, a Groebner basis, a fit, a simulation or any retained record, in Cayley-Dickson, Clifford and hypercomplex algebra, linear algebra, quantum circuits or numerical physics.
---

# Write exact research Python

A research script here is a record producer: it computes a result, proves to itself that the result supports
every sentence written about it, and reproduces its own bytes on demand. Each rule below names its mechanism and
the measurement or incident behind it. Repository guides outrank this skill: in gororoba-quantum read `AGENTS.md`,
`ci/AGENTS.md` and `docs/PYTHON.md` first, and in another repository read its guide for the script shape it
uses ([references/record-script.md](references/record-script.md), "Other repositories").

## 1. Choose the arithmetic before the first line

- An exact claim takes exact arithmetic end to end: Python `int`, `fractions.Fraction`, python-flint `fmpz`,
  `fmpq`, `fmpz_mat`, `fmpq_mat`. Float tolerances decide nothing about rank, nullity or membership in a rank
  locus; a ball enclosure that excludes zero proves a minor nonzero, and no precision proves a value zero.
- For one integer matrix, the rank modulo a prime bounds the rational rank from below, and a finite-field null
  space certifies nothing over Q. Certify the other side with a rational kernel whose vectors are checked against
  the integer matrix in Python integers. A difference of two modular ranks is no bound in either direction.
- Fixed-width NumPy integers wrap silently. Use them for index and sign tables with a proved bound, never for
  products or counts that grow.
- Polynomial identities are checked in a polynomial ring by expansion to zero. Carry the imaginary unit as a
  formal symbol reduced by i^2 = -1; `sympy.re`, `sympy.im` and `factor` on expressions of a dozen variables
  cost minutes where the ring computation costs under a second.
- A record stores values that no library formats: booleans of checked identities, integers, sorted term lists.
  A printed factorization changes with the library release and breaks the byte comparison.
- Pose the cheapest computation that decides the claim before the general one: a colon test in seconds decided
  what a global radical left unfinished after 13.85 hours.

Library by task, with the measured failure of the obvious alternative: [references/libraries.md](references/libraries.md).
Cayley-Dickson and Clifford libraries (qualification procedure, audit table, pitfalls): [references/hypercomplex.md](references/hypercomplex.md).

## 2. Anatomy of a record script

- The module docstring states the claim, the inputs, the arithmetic and that no random draw enters, or which
  seeds do.
- One pure module-level function per independent item, taking one picklable argument and returning a
  JSON-ready dict; the pool maps it, the test imports it, the self-test mutates its input.
- `require(condition, message)` raises; `assert` disappears under `python -O`.
- `build_result()` computes, `validate(result)` holds a `require` for every sentence the README states, and
  the file is written only after `validate` returns. A README sentence with no `require` behind it is a defect
  a reviewer will find.
- Three modes in one exclusive group: `--out PATH`, `--check PATH` (recompute, compare bytes) and
  `--self-test`. Serialize with `json.dumps(result, indent=1, sort_keys=True, allow_nan=False)`
  and a final newline; without `allow_nan=False` a NaN or an infinity is written as a token JSON does not define.
- State the scope of a scan in the words of its loop bounds. "Every slice" for a loop over one family of slices
  is a claim the code does not support.

The annotated template [examples/record_template.py](examples/record_template.py) runs as written; start from it.
Details and the shapes other repositories use: [references/record-script.md](references/record-script.md).

## 3. Controls that can fail

- Every control is a pair: the property holds on the record's input and fails on a mutant. Mutate the input,
  never a literal the check compares with itself.
- Recompute each expected number inside the control. A control that compared a Gram operator with 75 I where
  r^2 + t^2 was 74 passed for every scalar operator.
- Choose the mutant so it fails for the named reason at a generic point: an index inside the same orbit still
  passes at a degenerate point.
- Write the prediction and its falsifier into the script before the first run, and keep it when it fails: the
  deviation is the finding. A scan written to confirm "dimension 32 only" found the dimension-64 family.
- Run the control that shows a result is special: the same computation one level down and one level up, or the
  shuffled and overlap-free null of a window statistic.
- Prefer a certificate cheaper to check than to find, and an independent recomputation that imports nothing
  from the first implementation.

Worked pairs and the statistical nulls: [references/controls.md](references/controls.md).

## 4. Parallelism, memory and hosts

- Time one unit and one no-op unit before any fan-out, and read CPU seconds beside wall seconds. A fleet ran
  at about 95 percent overhead because each call walked the whole search path.
- Compare two implementations by alternating their runs, at least five each, and report the median and the range.
  Check that the timed region holds the work, and cap a claimed saving at the changed part's share of the whole.
- Run a bounded serial pass first. Independent CPU-bound items that need more go through an order-preserving
  process pool (the repository's, where it has one), started with spawn, one BLAS and OpenMP thread per worker. A pool with a minimum-items threshold runs a short list serially: pass
  the threshold explicitly when items take seconds (53 items below a 64-item threshold: 85 s serial, 29 s pooled).
- Draw every random input in generator order first, then map, so pooled and serial runs write the same bytes.
- Batch before pooling when per-call overhead dominates: 31,599 solver calls took 6,961 s, one batched call 45 s.
- A driver sets no address-space limit on itself; children inherit `RLIMIT_AS` and die far below their real
  limit. The memory limit of a job is host-specific: read the host's rule before choosing one.
- Keep heavy computation off the machine the interactive session runs on, where a shared session can be killed with
  it: run it through a visible script, on a compute host where one is available, and compare the sha256 of each result on return.

Pool, caps, checkpoints and the host rules: [references/resources.md](references/resources.md).

## 5. Reproducibility

- Deterministic enumeration needs no seed. Every new random seed comes from the repository's seed source, each
  value used once; a reproduction imports the earlier seed by name.
- Float bits move with thread count, summation order, `x ** 2` against `x * x`, `einsum` against `@`,
  CPU dispatch and library release. Compare exact objects exactly, and floats by a stated law or tolerance on
  the quantity the claim is about, never optimizer coordinates.
- Run tools through the repository's pinned runner, and record the versions the result depends on where the
  byte comparison excludes them: in a sidecar file, or under a key that `--check` removes from both sides before it
  compares.

## 6. Before the push

Run the repository's formatter, linter and type checker on every touched file through its pinned runner; run
the script under `-B -W error`, and its self-test again under `-O`. A new record brings its ledger rows, its
map row, its gate entry and a bounded test file in the same change. Push under the authorization the repository requires (`land-changes-through-pr` of the orchestration plugin states
the gate), and read the hosted checks once after the push.


Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
