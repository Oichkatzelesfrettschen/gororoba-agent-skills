---
name: write-technical-manuals
description: Source-grounded documentation suites for user guides, manual pages, programming guides, hardware references, and parts lists. Parallel drafting is followed by a claim-by-claim source audit before publication. Use when writing or auditing a manual, guide, man page or hardware reference from source.
---

# Write Technical Manuals

A doc suite is only as good as its weakest unsourced claim. Generated docs read
fluently and are confidently wrong: fabricated experimental results, mislabeled
algorithms, stale golden values, wrong register offsets, wrong identifier names.
The method is a source-grounded fan-out plus a non-negotiable accuracy pass that
treats every load-bearing claim as guilty until cited.

## The five docs (decompose the subsystem into all of them)

The wording below comes from documenting a GPU driver subsystem (environment gates, probes, harnesses, registers);
map each term to its counterpart in the subsystem at hand.

- **user guide** -- how an operator runs it: every env gate / flag with exact
  semantics, the probe + harness recipes, how to read the oracles, known caveats.
- **manpages** -- one terse man-style entry per env var / binary / harness
  (NAME, SYNOPSIS, DESCRIPTION, DEFAULT, SEE ALSO).
- **programming guide** -- the code architecture for an engineer extending it:
  each component (dispatch, classifier, the passes, the oracle) with file:line.
- **hardware/mechanism manual** -- the silicon/protocol decomposition, derived
  stepwise (the fetch path, the registers, the numeric envelope, the quirks).
- **BOM** -- exhaustive enumeration tables: every source file, env gate, register
  (offset + name + role), shader, harness, probe, buffer -- each row with a
  citation.

## Fan-out

One agent per doc, where the operator's rules on subagents allow the count and the
model and, on metered billing, a budget the operator states or has written down; each agent spends the
operator's quota. Without that, draft the docs in sequence. Batch to the project's concurrency rule
(waves of <=3 if the tree caps concurrent subagents). Every agent prompt carries:
- list the exact source files to read and require a file:line citation per
  mechanism claim;
- mark inferred-not-sourced facts `[INFERRED]`;
- enforce house style: emoji-free text, no AI/model labels in the text or headers,
  mechanism-named and declarative (no WHY/WHAT/HOW headers), recursive
  decomposition, stepwise derivations;
- **write to an ABSOLUTE output path.** A relative path resolves against each
  agent's own cwd and scatters the docs across different roots. Give the full
  `<absolute repo root>/docs/<subsystem>/<name>.md`.

## The accuracy review (mandatory, never skip)

A final adversarial pass (field-aware, read to break each claim)
reads every doc AND spot-checks its load-bearing claims against the real source.
It reliably catches: fabricated results stated as fact (an experiment "confirms"
something that was never run); wrong algorithm names (CRC-32 vs FNV-1a from the
literal constants); stale golden values (a checksum that predates a code change);
wrong register offsets (every offset in a table can be wrong); wrong identifier
names that are no-ops (an environment gate cited as `DRV_XFORM_VERIFY` where the code reads
`DRV_R2VB_XFORM_VERIFY`). Output a
per-defect list (doc, claim, why-wrong, fix) and a per-doc verdict; do not rewrite.

## Applying the fixes -- re-verify at the call site

The review's fixes are themselves claims. Two traps:
- A defect found in one doc is often a global string fix (a wrong gate name, a
  stale golden) -- apply it everywhere with the exact verified replacement.
- But a value that is wrong in one place can be RIGHT in another. Verify each fix
  at its own call site against source, not by blanket find-replace. Concrete:
  one verify tolerance was 0.05f (positions) while another was 1e-4f
  (varyings); blindly globalizing the review's "1e-4" fix would have corrupted
  the correct 0.05 site. Read the source line each claim describes before editing.
- Distinguish a value used as a live default (must be current) from one cited as
  history (a stale golden documented AS stale is correct to keep).

## Hand-off

The output is the five docs in one canonical dir, every load-bearing claim
cited, the accuracy review's defect list resolved with each fix re-verified at
its source call site, and any residual `[INFERRED]` or open-gap items listed
explicitly rather than papered over.

## Tools

`references/tool-inventory.md` lists the document-extraction and
publishing packages this skill draws on, for pulling text out of vendor
PDFs and scanned manuals that a manual must cite.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
