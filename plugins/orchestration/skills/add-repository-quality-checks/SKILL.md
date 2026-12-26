---
name: add-repository-quality-checks
description: Repository quality-gate work for linters, tests, artifact and schema verifiers, Make or CI integration, emoji-free text enforcement, warnings-as-errors, and offline tests. It covers gate verdict integrity (skip versus pass, hermetic verdict environments, calibration on known-good and known-bad input) and ratchet gates, and POSIX sh and dash idioms for automation scripts (guarded dot-source, closing inherited descriptors in a child shell, set -eu, cleanup traps, shellcheck -S error, exporting PYTHON). Use when adding or repairing a linter, test, verifier or CI gate, when a gate's verdict is in doubt, or when writing or debugging a shell script that runs under sh or dash.
---

# Add Repository Quality Checks

## Use when

- The user wants to add or tighten checks (lint, tests, verifiers, artifact integrity).
- The repo has strict constraints (warnings-as-errors, emoji-free text, reproducibility).

## Gate design principles

- Make failures actionable: error messages should name the exact missing file/claim/row.
- Keep checks fast and deterministic.
- Separate concerns:
  - Unit tests: small invariants.
  - Verifiers: repo integrity (docs, artifacts, hashes, schemas).
  - Fetchers: network I/O scripts (never tests).

## Common verifiers (portable patterns)

- Claims source-index verifier:
  - Open claims must reference at least one `docs/external_sources/*.md`.
- Tasks artifact-link verifier:
  - Backticked paths in the tasks tracker must exist.
- Artifact registry verifier:
  - Cached external files must appear in a provenance registry.
- Overclaim phrase linter:
  - Flag banned phrases unless marked speculative.

## Gate verdict integrity

- A gate that cannot reach its subject reports `skip` with the reason, never
  `pass`. A fatal error inside a yes/no read (a failed `git` call, an unreadable
  file, a missing tool) fails the check, because an error read as "no" reports a
  clean result for work that never ran.
- Success means completed work. A command reports success only for the work it
  finished, counts matches, observations, and skips separately, and fails on an
  empty or withheld result. A summary line states the count of items checked, so
  a gate that scanned nothing is visible.
- Acceptance evidence names a pushed commit: the gate refuses a dirty tree and
  rechecks `HEAD` after the run.
- Run a verdict-producing read in a hermetic environment: an allowlist of
  variables (`PATH`, `HOME`, `LC_ALL=C`, `TZ=UTC`), a bare repository over
  alternates for git reads, and an attestation written outside the tree it
  attests.
- A gate that anchors on text declares each needle's multiplicity; an
  "appears later" walk matches another occurrence, and its negative control
  passes for the same wrong reason.
- Calibrate each new gate, linter, probe, or verdict script on one known-good
  and one known-bad input in the change that adds it. A gate that passes input it
  should reject reports nothing.
- Show that a test carries its claim: break the subject once per claim, one
  claim at a time, and require red. Confirm that the edit applied (the old text
  occurs once, the bytes differ) and that the tested path runs it, start from a
  green baseline in the same harness, and restore the saved copy, never `HEAD`,
  which drops uncommitted work.
- Judge a run by its exit status, read from the same run: a suite can print
  that every test passed and exit 1, a pipe reports its last command, and a file that
  fails at import can report zero tests.

## Wiring into gates

- Prefer a single `make check` entrypoint.
- Add new verifiers to a fast target (often `make smoke`).
- Pin a third-party GitHub Action by its 40-character commit with the version in
  a comment, since a tag can move to other code.
- Run with warnings-as-errors (e.g., `PYTHONWARNINGS=error`).

## Rollout strategy

1. Add the verifier with narrow scope.
2. Fix violations it reports.
3. Only then wire it into default gates.
4. For large lint expansions, add stats targets and burn down incrementally.
For an existing violation set, grandfather the current violations and fail on a
new or worsened one (a ratchet). Keep open-debt gates in a named known-red
target that a gate edit cannot promote.

## What not to do

- Do not add network access to tests.
- Do not silently downgrade failures to warnings.
- Do not broaden enforcement scope without updating the documented policy.
- Gate emoji and typographic substitutes, keep symbols that carry meaning, and
  exempt vendored trees.

## Tool-inventory reconciliation

`"$PYTHON" scripts/validate_tool_inventories.py --registry FILE [--skills-root DIR] [--check-launchers]` (the registry also comes from `TOOL_REGISTRY`, one JSON object per line with a `package` key; the skill tree holding the script is the default root, and inventories that span several plugins need a `--skills-root` that holds them all) checks that a
host's tool registry (a JSON-lines list of installed packages you keep) and the skills' `references/tool-inventory.md` tables name the same packages, each owned by one
skill with a filled launcher cell, and exits 1 on an orphan, a phantom, a duplicate owner or an empty cell.
`--check-launchers` also resolves each launcher on `PATH` and prints the absent ones as a report: it changes no exit
status, because one inventory spans several hosts, so read the `launchers absent` line and never the closing `OK`
as the verdict on launchers.

## POSIX shell automation

Read [references/posix-automation.md](references/posix-automation.md) before writing or debugging a script that runs under
`sh` or dash: the guarded dot-source, closing inherited descriptors in a child shell, `set -eu` with a cleanup trap,
`shellcheck -S error`, and exporting `PYTHON` to child shells.

## Tools

`references/tool-inventory.md` lists the linters this skill draws on for
the repository's own tooling. The heavier static analyzers that a
gate can call live in the `analyze-source-code` inventory of the systems plugin.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).

