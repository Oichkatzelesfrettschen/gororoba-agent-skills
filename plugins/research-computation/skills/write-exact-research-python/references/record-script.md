# The record script

## Shape in gororoba-quantum

1. Docstring: the claim, the definitions with their index conventions, the arithmetic, the scope of every scan in
   the words of its loop bounds, and "No random draw enters" or the seed source.
2. `ROOT = Path(__file__).resolve().parents[N]`, `sys.path.insert(0, str(ROOT / "gororoba_quantum"))`, then
   `import cd_core` and `import parallel` (the modules form no package).
3. Constants named for meaning, then small typed helpers, then one function per statement of the record.
4. Item functions for the pool are module-level and take one tuple; a lambda or a closure does not pickle
   under spawn.
5. `build_result` assembles a dict, calls `validate`, and returns; `main` adds source digests and writes.
6. `validate` mirrors the README: one `require` per stated number, count, support set and sign table. After
   writing the README, read it sentence by sentence against `validate`.
7. `self_test` holds the paired controls of [controls.md](controls.md) and prints their count.
8. `main() -> int` and `raise SystemExit(main())`.

Export `PYTHON` before any gate or check command (an unexported variable makes every gate exit 127), and start
Python with `GLIBC_TUNABLES=glibc.rtld.optional_static_tls=4096`, which the combined Qiskit Rust and Aer OpenMP
extensions require. Run as `"$PYTHON" -B -W error SCRIPT --check RECORD`, and the self-test also with `-O`. A record that passes
`--check` on one host and fails on another names a value that depends on a library or a CPU: remove it from the
record or move it where the comparison excludes it.

## What belongs beside the script

- `README.md` in the evidence directory: conventions, numbered statements each naming its record key, relation
  to earlier records, open items. Chronology, reviewer names and session narrative go to the review record.
- A bounded test file that imports the script and checks one row of each kind in seconds.
- Ledger rows, one per finding, with an open row for each hypothesis; the map row; the gate entries. A check
  whose command runs the script more than once, or that takes the whole CPU allocation, keeps its own gate; a
  routine `--check` or `--self-test` joins the grouped record-check and self-test tests (gororoba-quantum `ci/AGENTS.md`).
- A newly imported distribution is registered in the library inventory the repository keeps
  (gororoba-quantum `docs/state/hypercomplex-libraries`, described in `ci/AGENTS.md`).
- A formula from a paper is read on the PDF page, cited by arXiv identifier or DOI with the theorem number, and
  restated in the record's notation.

## Other repositories

- gororoba-math `ci/`: standard library where possible, `"$PYTHON" -I`, subcommands `cases`, `compare` and
  `mutate` in place of the three modes, exit codes 0 agree, 1 differ, 2 unreadable; a checker is calibrated on
  known-bad inputs before its verdict counts.
- A tool that changes files (infrastructure automation, for example): `--write` gates every file change and the default lists
  the plan; writes go through a temporary file, `fsync` and `os.replace`; ruff selects `E, F, W, I, B, UP, S, BLE` and mypy runs strict.
- gororoba-open tracks no Python.

## The template

[../examples/record_template.py](../examples/record_template.py) is a complete record producer on the standard
library: Cayley-Dickson multiplication by doubling, an exact claim about dimensions 8 and 16, `validate`,
three modes and three paired controls. Copy it, replace the item function and the claims, and keep the shape.
