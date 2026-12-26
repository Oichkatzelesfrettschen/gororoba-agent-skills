# Lean toolchain: elan, Lake, lean

Evidence classes: **measured** means run on Lean 4.35.0 (commit eb6cafb),
Lake 5.0.0, elan under `~/.elan`, on 2026-11-15, or on 4.38.0-rc2 (commit
f0762da) on 2026-12-25 where a line names it; **help** means the text
of `lake help CMD` or `lean --help` on 4.38.0-rc2
([commands-generated.md](commands-generated.md) holds all of it);
**manual** means the Lean reference manual
(https://lean-lang.org/doc/reference/latest), chapter named; **notes**
means the release notes of the version named. The manual was read from
leanprover/reference-manual at f8022802, whose own toolchain is
v4.36.0-rc2, so a manual statement can describe 4.36; the lakefile fields
below were each found in the `lakefile-toml-schema.json` of the lean4
tag v4.35.0.

## elan and the pinned toolchain

- `lean-toolchain` in the project root holds one line, for example
  `leanprover/lean4:v4.38.0-rc2`; elan reads it and fetches that release on
  first use. Outside a project with no default toolchain, `lean` fails
  with `no default toolchain configured` (measured), so a scratch
  directory needs its own `lean-toolchain` file.
- The toolchain directory of 4.38.0-rc2 holds `lean`, `lake`, `leanc`,
  `leanchecker` (exports alone, [trust.md](trust.md)),
  `leanchecker-paranoid`, `leanexport`, `con-leche`, `con-ron`,
  `leantar`, `leanir`, `lean-beam`, `cadical` and an LLVM tool set
  (measured). `lean4lean` and `nanoda_bin`, bundled from 4.35 on, are
  out until they follow the new kernel (lean4 PR 16903), so a script that
  requires them stops on 4.38.
- `elan show`, `elan toolchain list`, `elan override set` manage
  installed releases (manual, "Elan").

## Lake commands (help)

| Command | Does |
|---|---|
| `lake build [TARGETS]` | build; a target is `[@[PACKAGE]/][TARGET|[+]MODULE][:FACET]`, so `+Module.Name` is one module, `@pkg/+A:c` its C file in package `pkg`, and a source path `Foo/Bar.lean` also names a module |
| `lake lean FILE [-- ARGS]` | build the file's imports, then elaborate it with the package's Lean arguments |
| `lake env CMD` | run CMD with `LEAN_PATH` and friends set; builds nothing |
| `lake exe NAME ARGS` | build and run an executable (Mathlib's `cache` is one) |
| `lake query TARGETS` | build and print target results, `--json` for JSON |
| `lake check` | export the default targets and replay them through the kernel in a sandbox; fail on a non-standard axiom; `--json` prints a report |
| `lake comparator` | check a solution module against a challenge module's statements, axioms and kernel |
| `lake lint`, `lake test` | run the configured lint and test drivers; `check-lint`, `check-test` report whether one exists |
| `lake shake [MODULES]` | find unused imports from the compiled objects; `--fix` rewrites, `--explain` shows why |
| `lake update [DEPS]` | re-resolve dependencies and rewrite `lake-manifest.json` |
| `lake cache get|put|add|clean|services` | Lake's own artifact cache |
| `lake clean` | remove build outputs |
| `lake pack`, `unpack`, `upload` | distribute build archives |
| `lake translate-config` | convert between `lakefile.lean` and `lakefile.toml` |
| `lake serve` | the language server |
| `lake samply EXE` | profile an executable with demangled Lean names |

Options that decide a gate (help):

| Option | Effect |
|---|---|
| `--wfail` | fail the build when a warning is logged |
| `--iofail` | fail when anything at all is logged |
| `--fail-level=LV`, `--log-level=LV` | the same, by level |
| `--no-build` | exit non-zero when a target is out of date; builds nothing |
| `--fail-fast` | stop scheduling after the first required failure |
| `-v`, `-q` | show command lines; hide progress |
| `-R`, `--reconfigure` | re-elaborate the configuration |
| `-K key=value` | set a configuration option |
| `--rehash`, `-H` | hash files instead of trusting `.hash` files |
| `--old` | rebuild only modified modules, ignoring transitive dependents: a development aid, no verdict |
| `--no-cache`, `--try-cache` | build locally; try downloadable build caches |
| `--keep-toolchain` | `lake update` leaves `lean-toolchain` alone |
| `--sandbox`, `LAKE_SANDBOX=1` | run the code of the package and its dependencies in a sandbox; without the option Lake runs it with your rights (4.38) |

Measured on a two-module project: `lake build` on a module holding
`theorem bad : 1 = 2 := sorry` prints the warning and exits 0;
`lake build --wfail` exits 1 and names the module.

## lakefile.toml

```toml
name = "GororobaMath"
defaultTargets = ["GororobaMath"]

[leanOptions]
autoImplicit = false

[[require]]
name = "mathlib"
scope = "leanprover-community"
rev = "v4.35.0"

[[lean_lib]]
name = "GororobaMath"
```

Fields the manual documents ("Lake", configuration): `leanOptions`
(options for every module, also seen by the language server),
`weakLeanArgs` and `moreLeanArgs` (extra `lean` arguments; the weak form
stays out of the build trace, so changing it rebuilds nothing),
`moreLeancArgs`, `moreLinkArgs`, `buildType`, `backend`,
`precompileModules`, `platformIndependent`, `testDriver`, `lintDriver`,
`srcDir`, `roots`, `globs`, `requiresModuleSystem`, `allowNonModules`,
`allowImportAll`. `buildType`, `moreLeancArgs` and `backend` change
compiled executables; they change no proof and no elaboration time.

Pin a dependency by a release tag in `rev` and commit `lake-manifest.json`,
which records the resolved commit of every package (Mathlib v4.35.0
resolves to 56a00585 with aesop, batteries, Qq, plausible, proofwidgets,
importGraph, LeanSearchClient and Cli).

## Mathlib cache

`lake exe cache get`, run in the package directory after `lake update`
or a fresh clone, downloads Mathlib's prebuilt objects for the pinned
revision; building Mathlib from source takes hours. It is an executable of
Mathlib, so a project without Mathlib has no `cache`. The Mathlib build
tree is about 7 GB, which is why gororoba-math keeps `.lake` outside the
checkout and shares `packages` between worktrees (its `AGENTS.md`).

## lean (help)

| Option | Effect |
|---|---|
| `lean FILE` | elaborate; messages on stdout; exit 1 on an error |
| `-o F.olean`, `-i F.ilean`, `-c F.c` | write the object, the index, the C output |
| `--json` | one JSON message per line with `severity`, `kind`, `pos`, `data` (measured: a `sorry` has kind `hasSorry`) |
| `-E KIND` | report messages of that kind as errors (measured: `-E linter.unusedVariables` exits 1 on an unused variable) |
| `-D name=value` | set an option, as `set_option` does |
| `--deps`, `--src-deps` | print the imports as object or source paths |
| `--profile`, `--stats` | per-declaration times; environment statistics |
| `-M MB`, `-T N` | memory limit; deterministic allocation limit |
| `-j N`, `-s KB` | elaboration threads; thread stack size |
| `-t N`, `--trust=N` | trust level; `0` re-checks imported modules and trusts no macro |
| `--run FILE ARGS` | call `main`; a run is no check of theorems beyond elaboration |
| `--setup FILE` | module setup JSON, which Lake passes |
| `--root DIR` | package root for the module name |

## Environment (manual, "Lake" and "Elan")

`LEAN_PATH` (object search path), `LEAN_SRC_PATH`, `LEAN_SYSROOT`,
`LEAN_CC`, `LEAN_AR`, `LAKE_HOME`, `LAKE_NO_CACHE`, `LAKE_CONFIG`,
`LAKE_CACHE_KEY` and the cache endpoints. A direct `lean` call outside
Lake needs `LEAN_PATH` to list each package's `.lake/build/lib/lean`
(measured: a Mathlib-importing file elaborates that way without taking
Lake's build lock, in 43 s at 3.5 GB peak for the imports of
`examples/mathlib/Structures.lean`).

## Concurrency between sessions

Two sessions that build into one `build/` can replace the objects the
other audits, so each worktree has its own `build/` (gororoba-math
`AGENTS.md`). hypothesis: Lake commands in a checkout whose build another
session is running wait on that build; `lake help` calls there took over
a minute here, and the cause was not isolated. One elaboration that imports all
of Mathlib peaks near 7 GB (measured), so count concurrent Lean processes against RAM.
