# Tool inventory: linters for checked-in tooling

Each row is a package this skill draws on, named as Arch Linux packages it (other
distributions rename some); none is assumed installed, so check a launcher with
`command -v` before relying on it. The
`Runs as` column is the actual launcher name, which frequently
differs from the package name -- check this column before
concluding a tool is absent. A parenthesized `Runs as` cell is a note in place of a launcher, such as how the tool is
reached (a library, binding or plugin path to import or load, where its files live, how it is built), why the row
does not apply or the package is to be avoided, or `(unknown)` for a launcher not yet identified.

A row describes a package where it is installed, and the inventory spans more than one host: `command -v LAUNCHER` on
the current host decides presence, and a step that needs an absent launcher reports `not run` with the package name.

| Package | Runs as | Purpose |
|---|---|---|
| cargo-audit | `cargo-audit` | RustSec advisory scan against Cargo.lock |
| cargo-deny | `cargo-deny` | License, advisory, and source-policy validation over the dependency graph |
| cargo-hakari | `cargo-hakari` | Generates a workspace-hack crate that unifies feature selection across workspace members, preventing rebuilds of the same dependency under divergent feature sets |
| cargo-llvm-cov | `cargo-llvm-cov` | Source-based coverage via LLVM instrumentation profiles |
| cargo-machete | `cargo-machete` | Fast regex and AST unused-dependency scan without compiling; verify a hit before deleting, since proc-macro and feature-gated dependencies yield false positives |
| cargo-nextest | `cargo-nextest` | Parallel test runner with per-test process isolation and machine-readable output |
| cargo-semver-checks | `cargo-semver-checks` | Detects semver-incompatible public API changes between crate versions |
| cargo-udeps | `cargo-udeps` | Compile-accurate unused-dependency detection; slower than cargo-machete but authoritative |
| pylint | `pylint` | Deeper Python static analysis for support tooling |
| rats | `rats` | Lightweight C/C++ security-pattern scanner for quick audit passes |
| ruff | `ruff` | Fast Python linter and formatter for probe scripts and analysis utilities |
