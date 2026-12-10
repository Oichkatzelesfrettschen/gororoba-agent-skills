# Rocq toolchain: commands, projects, warnings

Evidence classes: **measured** means run on Rocq 9.3.0 (OCaml 5.5.1,
rocq-stdlib 9.2.0, dune 3.23.1) on 2026-11-15; **help** means the text of
`rocq SUBCOMMAND --help` on that install; **manual** means the 9.3 reference
manual (https://rocq-prover.org/doc/v9.3/refman), section named.

## One binary

`rocq` dispatches every tool (manual, "The Rocq Prover commands"; help):

| Subcommand | Old binary | Does |
|---|---|---|
| `rocq compile`, `rocq c` | `coqc` | compile `.v` to `.vo` |
| `rocq repl`, `rocq top` | `coqtop` | toplevel; `-batch` exits after the command line |
| `rocq check` | `coqchk` | re-check compiled modules with the standalone checker |
| `rocq dep` | `coqdep` | print dependencies |
| `rocq makefile` | `coq_makefile` | generate a Makefile from a project file |
| `rocq doc`, `rocq tex`, `rocq wc` | `coqdoc`, `coq-tex`, `coqwc` | documentation and counts |
| `rocq native-precompile` | `coqnative` | precompile for `native_compute` |
| `rocq find` | none | load-path information for findlib packages |
| `rocq timelog2html` | none | merge a timing log with its source |
| `rocq votour`, `rocq workmgr`, `rocq preprocess-mlg` | `votour`, `coqworkmgr`, `coqpp` | object inspection, worker tokens, plugin grammar |

The old names remain as compatibility shims. `rocq -e '...'` is not a
command: the driver answers `Unknown subcommand -e` (measured). Run a
query through `rocq repl -q -batch -l FILE.v` (measured).

## Options of `rocq compile` and `rocq repl` (help)

| Option | Effect |
|---|---|
| `-Q DIR LOGICAL` | map DIR to LOGICAL; subdirectories need qualified names |
| `-R DIR LOGICAL` | the same, recursively, with short names resolvable |
| `-package PKG` | add a findlib-registered Rocq package and its dependencies to the load path (new in 9.3) |
| `-I DIR` | OCaml plugin search path, not a Rocq load path |
| `-w LIST` | warning configuration, below |
| `-q` | skip the user rc file; use it in every scripted run |
| `-o F.vo` | output file; its base name must equal the source's (measured) |
| `-time`, `-time-file F` | per-command timing to stdout or to F |
| `-profile F` | Chrome-trace JSON of the compile (measured: writes `traceEvents`) |
| `-profile-ltac` | per-tactic profile |
| `-m` | heap size at exit |
| `-set "Flag"`, `-set "Opt=v"`, `-unset "Flag"` | as `Set`/`Unset` at the top of the file |
| `-compat X.Y` | load the compatibility file of an older version |
| `-noinit` | start without `Corelib.Init.Prelude` |
| `-vos`, `-vok` | interface-only build and proof-only check; no verdict, see [trust.md](trust.md) |
| `-bytecode-compiler yes|no`, `-native-compiler yes|no|ondemand` | reduction machines |
| `-type-in-type`, `-impredicative-set`, `-allow-rewrite-rules`, `-indices-matter`, `-allow-sprop`, `-disallow-sprop` | change the theory; see [trust.md](trust.md) |
| `-mangle-names X` | rename auto-generated names, to find proofs that depend on them |
| `-config`, `-where`, `-print-version` | the build's configuration |

## Warnings (measured on a file with one `From Coq` deprecation)

| `-w` value | Exit status | Reading |
|---|---|---|
| none | 0, warning printed | default set displayed |
| `+default` | 1 | every warning of the default set is an error |
| `+all` | 1 | every warning is an error |
| `+deprecated` | 1 | one category as error |
| `+deprecated-since-9.0,-rewrite-rw` | 1 | mix: one category fatal, one silenced |
| `-deprecated` | 0, silent | category disabled |
| `all` | 0, warnings printed | every warning enabled, none fatal, including those off by default: a gate must search the log |
| `@all`, `@deprecated` | 0, warning printed | no effect: `@` is no prefix, so the token is an unknown warning name and the default set applies |

Measured on `Axioms single : nat.`, whose warning `plural-command`
(category `pedantic`) is off by default: no option and `-w @all` print
nothing and exit 0; `-w all` prints it and exits 0; `-w +all` exits 1.
The manual gives two prefixes only: `-` disables and `+` makes an error
(`Warnings` option). A build under `-w @all` therefore sees the default
set and no more.

Each warning prints its name and categories in brackets, for example
`[deprecated-from-Coq,deprecated-since-9.0,deprecated,default]`. Inside a
file, `Set Warnings "+name,-other".` configures the same sets, and the
attribute `#[warnings="-name"]` scopes a setting to one command (manual,
"Warnings" option and attribute).

## Project file and generated Makefile

`_RocqProject` (the name `_CoqProject` is still read) holds load-path
options, `-arg OPT` lines passed to `rocq compile`, and the source list:

```
-Q theories Demo
-arg -w
-arg +default
theories/A.v
theories/B.v
```

`rocq makefile -f _RocqProject -o Makefile.rocq` writes the Makefile
(measured). Without `--rocq-package NAME` it prints a deprecation notice;
`--no-rocq-package-warning` silences it, and `--rocq-package` selects the
9.3 findlib install layout and needs exactly one `-Q` or `-R` (help).

Targets and variables of the generated file (read from the 9.3 output):

| Use | Form |
|---|---|
| build | `make -f Makefile.rocq -j N` |
| one file | `make -f Makefile.rocq theories/A.vo`, or `only TGTS="..."` |
| interfaces, then proofs | `vos`, `vok` |
| standalone checker over the project | `validate` |
| time per file | `TIMED=1`; `pretty-timed`; `make-pretty-timed-before`, `make-pretty-timed-after`, `print-pretty-timed-diff` |
| time per command | `TIMING=1` writes a `.timing` file beside each source |
| extra compile flags | `COQEXTRAFLAGS="..."`; checker flags `COQCHKEXTRAFLAGS` |
| verbose commands | `VERBOSE=1` |
| documentation | `html`, `gallinahtml` |
| cleanup | `clean`, `cleanall` |

## Dune

Rocq 9.3 requires dune 3.21 for the `rocq.theory` stanza (manual, changes
9.3). This project builds on dune 3.23.1 (measured):

```
; dune-project
(lang dune 3.21)
(using rocq 0.11)

; theories/dune
(rocq.theory
 (name Demo)
 (theories Stdlib)
 (flags :standard -w +default))
```

`dune build` leaves objects under `_build/default/`. The older spelling
`(using coq 0.8)` with `coq.theory` belongs to pre-9.0 projects. Keep one
build system per tree: a `.vo` beside a source and another under `_build`
produce "inconsistent assumptions" errors when both are on the load path.

## Standard library split and import spelling (measured)

- `Corelib` (package `rocq-core`) is the prelude, SSReflect and the
  primitive types; `Stdlib` (package `rocq-stdlib`, its own repository and
  version line: 9.2.0 beside Rocq 9.3.0) holds Arith, ZArith, Lists, Reals
  and the decision procedures; `Ltac2` is its own root.
- Write `From Stdlib Require Import Lia ZArith.`,
  `From Corelib Require Import ssreflect.`,
  `From Ltac2 Require Import Ltac2.`
- `From Coq Require ...` and `Require Import Coq.Lists.List.` still load
  and warn `deprecated-from-Coq`; a bare `Require Import Lia.` warns
  `deprecated-missing-stdlib`. Both are errors under `-w +default`.

## opam

- Package layers: `rocq-runtime` (binaries), `rocq-core` (prelude),
  `rocq-stdlib`, and `rocq-prover` as the metapackage; `coq`, `coq-core`
  and `coqide-server` remain as compatibility packages.
- Released libraries come from `https://rocq-prover.org/opam/released`;
  names beginning `rocq-` are the current ones and many `coq-` names
  remain.
- Test a new library with `opam install --dry-run --show-actions PKG`
  first, one opam command at a time. Parallel opam commands on one root
  fail on its lock and read as conflicts (measured: 20 of 30 packages
  reported a conflict in a parallel run and 17 of those 20 resolved when
  run alone).
- A plan that says `recompile` rebuilds installed libraries. Try it in a
  copy of the switch (`opam switch export`, then `opam switch import` into
  a new switch), because a qualified switch is evidence.
- `rocq compile -config` prints the build's configuration; on the build measured here
  `COQ_NATIVE_COMPILER_DEFAULT=no`.

## Build-specific capabilities (measured on one build; reread on yours)

| Feature | State here | Consequence |
|---|---|---|
| `native_compute` | disabled at configure time | falls back to `vm_compute` with warning `native-compiler-disabled`, an error under `-w +default` |
| `AllocLimit`, `alloc_limit` (new in 9.3) | parsed; ignored with warning `no-memprof-limits` | no allocation limit is enforced without the OCaml library memprof-limits |
