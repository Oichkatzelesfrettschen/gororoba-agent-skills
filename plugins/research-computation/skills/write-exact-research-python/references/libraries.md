# Library by task

Each row gives the choice, the mechanism, and the recorded failure of the obvious alternative. Source keys:
Q = gororoba-quantum, M = gororoba-math; paths are repository-relative.
Evidence classes: measured (a number in the source), documented (the source states the rule), published.

| Task | Use | Mechanism and evidence |
|---|---|---|
| Exact integers and rationals | Python `int`, `fractions.Fraction`; convert a float to its exact rational before comparing | documented: Q `gororoba_quantum/cd_core.py` refuses bool and float in exact entry points; M `ci/compare_estimator.py` hands exact rationals to both provers |
| Exact rank, determinant, null space | python-flint `fmpz_mat`, `fmpq_mat`; `nmod_mat` for a modular lower bound | documented: Q `docs/PYTHON.md` ("Move exact work to FLINT"); Q `scripts/exact_rank.py` gives `rank_mod` and `rational_kernel` and its callers check kernel vectors in Python integers |
| Rank over Q from modular data | lower bound mod p plus an exact upper bound | a single matrix has rank_p <= rank_Q; a difference of ranks does not transfer (Q ledger row A5-316: 10 modulo p, 9 over Q, after 130,000 s and 20,000 s runs without a verdict) |
| Rigorous float linear algebra | python-flint `arb_mat` directly | measured: an object-array matmul through a NumPy wrapper reached 29.8 GB on a 576 x 256 matrix |
| Float rank | never as a verdict | documented: NumPy `matrix_rank` thresholds singular values at `S.max() * max(M, N) * eps` |
| Fixed-width integers | index and sign tables only | documented: NumPy types page, `100 ** 9` wraps in 32 bits |
| Polynomial identities | `sympy.Poly` or a polynomial ring over ZZ or QQ, expansion to zero | measured in gororoba-quantum (SymPy 1.14.0): a 14-variable restriction took 541 s through `re`, `im` and `factor`, and under 1 s as a `Poly` in a formal unit |
| SymPy ground types | pin `SYMPY_GROUND_TYPES` | documented: division of ZZ elements returns a float by default and raises under the flint ground types |
| Groebner bases, ideals | Singular in global orderings; msolve for modular eliminations | measured: Q `docs/runbooks/computer-algebra.md`, local orderings ran past an hour at tens of GiB where the global route takes seconds; the msolve and Singular crossover depends on the ideal, so measure it |
| Solver subprocess | `stdin=subprocess.DEVNULL`, parse marked result lines, treat stderr and error prefixes as failure | documented: Q `docs/runbooks/compute-flags.md` (a solver reading stdin ended with exit 124) |
| Float least squares | `scipy.linalg.lstsq` with `gelsy`; never normal equations | measured: Q `docs/runbooks/library-flags.md`, precision score gelsy 49.9, gelsd 48.8, gelss 47.2 |
| Sampling from an exact law | one `numpy.random.Generator`, draws first, then the map | documented: Q `ci/AGENTS.md`; NumPy's seeded `Generator.binomial` changed between releases (Q `docs/PYTHON.md`) |
| Simulator seeds across a batch | one seed policy per question; never merge or split batches of a seeded run | measured: Aer 0.17.2 seeds circuit k of one run as `seed_simulator + 2113 k`, so batch boundaries change counts (Q `docs/runbooks/simulation-cost-levers.md`) |
| Circuit simulation | the substrate the repository's routing rule names; Aer's own OpenMP as the only parallelism | documented: Q `AGENTS.md` ("QPU time and calibration") routes by qubit count; measured: a GPU lost to the CPU at 7 qubits (Q `library-flags.md`) |
| Cayley-Dickson products | the specification module `cd_core` (`cd_sign`, exact multiply); a package result enters only through a declared map checked on every basis pair | documented: Q `AGENTS.md` ("Grounding and algebra"); the library choice and the qualification procedure are in [hypercomplex.md](hypercomplex.md) |
| Left-multiplication tables | signed permutation matrices built from `cd_sign`: column q of L_(e_k) holds the sign in row k XOR q | used in Q `scripts/a5_null_slice_boost_algebra.py`, compared with `cd_core` on all tables |
| JIT and vectorized rewrites | only with a bit comparison against the scalar code | measured: Q `docs/runbooks/vectorized-fits.md`, a Numba kernel differed in 62,143 of 65,536 values |

Conventions that cost a session when missed (Q `AGENTS.md`, "Grounding and algebra"): `a -> L_a` is linear and no
algebra homomorphism; `|0>` encodes e_0 = 1, the identity. Over Q(i) a modular computation takes a prime
p = 1 mod 4, where -1 has a square root (from gororoba-quantum `docs/PYTHON.md`; reopen before use).
