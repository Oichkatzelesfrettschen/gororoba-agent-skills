# Statement audit with lake comparator

Measured on Lean 4.35.0 with Lake 5.0.0 on 2026-11-15
(`../examples/comparator`), and the first two rows again on 4.38.0-rc2 on
2026-12-25 with the same verdicts; the configuration grammar is
`lake help comparator` ([commands-generated.md](commands-generated.md)).
The project layout is mined from openai/math at 7ef5c0cc (Apache-2.0,
Lean 4.34.1), read as text; its claims carry verdicts at the end.

## The problem it solves

A kernel verdict covers the theorem as stated. In a long development the
statement sits behind hundreds of definitions and lemmas, so "the proof
checks" says little until someone has read what was proved. The
comparator splits the two jobs:

- a **challenge module** holds the statement and exactly the definitions
  it needs, with `sorry` for each proof. It is short and is the only
  file a reader must understand;
- a **solution module** holds the real development and a theorem of the
  same name;
- `lake comparator` checks that each named theorem of the solution has
  the challenge's statement, uses only the permitted axioms, and is
  accepted by the kernel on an export, in a `bwrap` sandbox.

## Configuration

```json
{
  "challenge_module": "Challenge",
  "solution_module": "Solution",
  "theorem_names": ["add_comm_demo"],
  "permitted_axioms": ["propext", "Quot.sound", "Classical.choice"]
}
```

`challenge_module`, `solution_module`, `theorem_names` and
`permitted_axioms` are required; `permitted_axioms` has no default,
because it is what the verdict means. `definition_names` lists
definitions the challenge leaves as holes for the solution to fill.
`external_kernels` names further checkers (`{"nanoda": ["nanoda_bin"]}`);
4.38.0-rc2 ships without `nanoda_bin`, so such an entry needs an install of
its own there.
The default file is `comparator.json`; `--config FILE` names another.
Both modules are build targets of the package. Exit 0 accepted, 1
rejected, 2 could not start.

## Measured

| Run | Result |
|---|---|
| `lake comparator` on `Solution` | `Lean default kernel accepts the solution`, `Your solution is okay!`, exit 0, 3.3 s, 0.11 GB |
| `lake comparator --config comparator-wrong.json` (`a + b = a + b` under the same name) | `Challenge and solution theorem statement do not match: 'add_comm_demo'`, exit 1, 3.4 s |
| `lake check` on a comparable project | 287 s: it replays every declaration, core included |

| `lake comparator` on `theorem quat_star_mul (a b : ℍ[ℚ]) : star (a * b) = star b * star a`, challenge and solution both importing `Mathlib.Algebra.Quaternion` (Mathlib v4.35.0 prebuilt, after `lake build`) | `Your solution is okay!`, exit 0, 7.4 s, 0.15 GB |

The comparator exports the named theorems with what they depend on, so
its cost follows the theorem's dependency closure where `lake check`
follows the whole project. On a Mathlib theorem that closure is small
enough to run in seconds (last row), so a challenge file per headline
theorem is practical for a Mathlib-based library.

## Two limits measured in gororoba-math

Both measured on 2026-12-03 with Lean 4.35.0 on x86-64 Linux under WSL
(gororoba-math `docs/archive/reviews/pfaffian-block-specialization/record.md`;
results ledger rows E40 and E41).

- The `bwrap` sandbox stops with "Can't bind mount ... Unable to mount
  source on destination" when `lean/.lake` is a symbolic link, the
  layout of a gororoba-math session worktree. The same comparison passed
  from a scratch worktree whose `lean/.lake` was a directory holding
  hard-linked packages and a copy of the build tree.
- A challenge that restates a definition whose elaboration creates an
  auxiliary proof referring to a private auxiliary declaration of its
  module fails with "Const does not match"
  (`Matrix.pfaffianFuel._proof_4` refers to its module's private
  `_proof_3`). Listing the definition under `definition_names` makes
  it a hole: the comparison then passed and rejected a wrong exponent,
  so it checks the theorem statements over the solution's definition. A
  changed definition under that configuration was not tested, so a
  separate comparison has to cover the definition itself
  (gororoba-math `ci/compare_pfaffian.sh` compares it with Rocq `pf`
  on integer cases).

## Layout for a library (the openai/math form)

- One challenge file and one JSON file per result, beside each other
  (`ComparatorChallenges/Name.lean`, `Name.json`), in a library of
  their own (`lean_lib ComparatorChallenges where globs := ...`).
- The challenge restates the definitions its statement uses, in the
  solution's namespace, with docstrings that say what each means; the
  solution's `main` theorem carries the same name.
- A catalog (`formalization.yaml`, the mathlib-initiative schema) maps
  each paper to its `comparator_config`, `declaration` and `file`, and
  a prose page per result states the scope: what the formal statement
  covers and what part of the paper it leaves out.
- A reader verifies a result by reading one challenge file and running
  one command.

For gororoba-math this would give each headline theorem of
`GororobaMath.CayleyDickson` a challenge file that restates
`CayleyDickson A` and its product in a few lines; the docstring rule of
its guide ("a module docstring states the convention the file fixes")
already asks for that text. gororoba-math's guide requires it from pull
request 32 on (challenge modules in a library of their own, outside the
gate). The `Challenge` library now exists there (the `Challenge.*` glob of `lean/lakefile.toml`;
`lean/Challenge.lean` imports the modules that do not clash), with a tracked configuration that names a challenge
module for each Lean row of `ci/headline-results.tsv`; restating a definition stays design work for the owner of the
statement.

## Other build practice in openai/math, with verdicts

| Practice | Where | Verdict |
|---|---|---|
| `fixedToolchain := true` on the package | `lean/lakefile.lean:8` | adopt where one toolchain is the only supported one: the field exists in the v4.35.0 lakefile schema; added in 4.30 so Lake's toolchain update prefers it and the cache need not key by toolchain (notes 4.30) |
| Every dependency required by commit hash, Mathlib included | `lean/lakefile.lean`, each `require ... @ "sha"` | adopt for retained results: a tag can move, a hash cannot; gororoba-math requires Mathlib by tag and records the hash in `lake-manifest.json`, which gives the same pin once the manifest is committed |
| "Declare shared dependencies last: Lake resolves later requirements first" | comment in `lean/lakefile.lean` | not reproduced: with a root package that requires `shared` at one revision and a dependency `a` whose own lakefile and committed manifest pin another, `lake update` records the root's revision whether the root lists `shared` before or after `a` (measured, Lake 5.0.0, local git packages). A root's own `require` is what overrides; its position did not matter here |
| One `lean_lib` per subject with `roots` and `globs`, so a part builds alone | `lean/lakefile.lean`, `lean_lib OAI.Analysis where roots ... globs := #[\`OAI.Analysis.+]` | adopt for a large library; the glob `N.+` matches strict submodules and `N.*` matches `N` and its submodules (manual, Lake configuration) |
| `autoImplicit` false in `leanOptions` | `lean/lakefile.lean:9` | already the rule in gororoba-math |
| Build failures of a very large library when `vm.max_map_count` is low; workaround `GLIBC_TUNABLES=glibc.malloc.mmap_max=0:glibc.malloc.arena_max=1` or Lean built with `-DMMAP=OFF` | `lean/README.md`, "Technical note: mmap" | not needed where `sysctl vm.max_map_count` reads 1048576 or more; keep as the first thing to read when a large build fails with a mapping error |
| External `comparator`, `landrun` and `lean4export` on PATH | `lean/ComparatorChallenges/README.md` | superseded on 4.35: `lake comparator` and `leanexport` ship in the toolchain |
| `"enable_nanoda": false` in each config | `ComparatorChallenges/*.json` | 4.35 spells it `external_kernels`; the old key is still accepted (help) |
| A library that pins Lean 4.34.1 | `lean/lean-toolchain` | below the release that ships the checkers; 4.34 itself carries the kernel fixes ([versions.md](versions.md)) |
