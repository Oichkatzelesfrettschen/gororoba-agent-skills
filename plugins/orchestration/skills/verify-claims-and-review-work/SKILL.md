---
name: verify-claims-and-review-work
description: Claim-to-evidence verification and field-aware skeptical review of code, proofs, findings, documentation, conjectures, debugging notes, vendor and capability claims, and plans. Triggers - critical, brutal, unsparing or skeptical review; falsify a claim; check claims against evidence. It decomposes claims, names falsifiers, runs decisive checks, records source hashes, and labels results confirmed, likely or unproven.
---

# Verify Claims And Review Work

## Operating rule

A claim is an evidence object, and a review is a claim-to-evidence audit of an
artifact. Belief becomes code, documentation, or a merge decision only after the
claim has an authority, a falsifier, a validation step, and a durable home. Each
check targets the cheapest fact that would make the claim false; what survives is
the narrower defensible truth. Verification mode checks a stated claim. Review
mode adds the adversarial read below. Both share every primitive.

## Primitives

### Claim decomposition

1. State the claim in one sentence and split it into atomic subclaims, each
   checkable alone.
2. Assign each subclaim an evidence tier: direct measurement or retained output;
   primary specification, standard, or manual; implementation source; test oracle
   or conformance result; generated summary, memory, or commentary.
3. Mark each subclaim `known`, `hypothesized`, or `speculative`.
4. Name the falsifier before the check: "this claim fails if ...".

### Decisive check

Run the cheapest check that can falsify the claim, and escalate only when it
leaves an important unknown. Run deterministic tools first: a linter, type
checker, compiler, or static analyzer finds mechanical defects for zero
reasoning tokens. Take the per-language table from
`references/field-rubrics.md`, run what is installed, bound the output,
attribute each finding to its tool (`ruff F841`), and rank it instead of
re-litigating it. A clean tool run
is evidence that the mechanical layer holds. Add `git diff --check`, `rg` for
banned APIs and secrets, and the repo's own lints, which encode the house
standard. A numerical or physics claim takes a five-line probe
(monotonicity, convergence order, conservation, dimensional check).

### Evidence table

For non-trivial work, build the table before editing:

| Subclaim | Authority | How found | Falsifier | Validation | Artifact |
|---|---|---|---|---|---|

`How found` names the search method (`rg`, `git grep`, language-server
references, analyzer query, spec section, manual page, retained bundle), never
only a path.

### Labels

Verdict labels: `confirmed` (a retained check supports it), `likely` (a stated
basis supports it, no decisive check ran), `unproven` (no support or only
commentary). A review names the same three as demonstrated, assumed, and
unsupported. A surprising failure stays a finding; the claim does not reshape to
fit it.

### Evidence classes and reconciliation

Build, runtime, conformance, and silicon results are separate classes; a later
class is never proven by an earlier one. When sources disagree, a controlled
reproducible measurement beats documentation, and a primary specification or
source beats a comment or summary. Preserve the strongest non-refuted content of
each side in a synthesis that states what is known, what changed, and what would
still falsify it. An older finding persists until its value is mined or its
supersession is recorded.

Three passing checks compose into a false positive when their sources correlate:
verify independence before claiming confidence, and re-derive the model in
reverse reading order. A negative observation bounds the conditions that
produced it; record rate, window, and load. It refutes exposure for those
conditions, and refuting the model takes contradictory field evidence.
Enumerate each mechanism already present before crediting an outcome to a new
one; a mechanism that predicts no better than an existing one displaces nothing.

### Readiness gate

A claim drives implementation only with an exact target and mechanism, a primary
authority or retained measurement, a named falsifier, a validation command or
evidence path, an artifact destination, and stated residual uncertainty. A claim
missing any item stays a hypothesis.

## The cardinal rule: no criticism without grounding

Every critical sentence rests on a technical fact: a spec clause, theorem, ISA
section, numerical property, measurable failure mode, named anti-pattern, or
repo doctrine rule. A finding with nothing under it is cut; manufacturing
problems to perform rigor fails the review. A correct artifact earns a plain
SOUND verdict; a review that invents defects fails as badly as one that misses a
real bug. Strip the adjective from each sentence of scorn; delete the sentence when no
technical claim remains.

Grounding must be true, not citation-shaped. A model asked to cite invents clause
numbers, section numbers, and line numbers most readily. Verify each external
locator against the artifact in front of you (read the line, grep the symbol,
check the value) or mark it "verify against the actual clause". Check an absolute
quantifier ("never", "always", "dead code", "cannot happen") across every input
class before writing it; in floating-point code a NaN reaching the guard makes
"this branch is dead" false.

## Review procedure

1. **Artifact and field.** State what the artifact is, what it claims to do
   (names, comments, docstrings, commit text), and which fields it spans
   (numerics, GPU or driver, systems, cryptography, ML or statistics, compilers,
   distributed systems, web security, build reproducibility, mathematics,
   physics). The field sets the rigor standard. State what you read: a sample of
   a large file, a diff or fragment (claim-versus-delivery needs context you
   may lack), or generated or vendored code (suppress structural findings that
   are normal in machine output).
2. **Rigor standard.** Read the detected field's section of
   `references/field-rubrics.md` with offset and limit. Weight the repo's own
   doctrine (`AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING*`) above generic advice and
   cite its rules by name. A field you cannot hold the artifact to is a stated
   limit; a bluffed standard breaks the cardinal rule.
3. **Adversarial read**, in this order:
   - claim versus delivery: each gap is a wrong artifact or a false claim.
     Against a written task, keep a list of its own, quoting the task line for
     each entry: a requirement missing or half met, a change the task did not
     ask for, and a requirement that looks done and follows the wrong rule;
   - reach of an addition: a new entry in a shared table, registry or enum
     changes every reader of it, so find the readers and the branch each takes;
   - hidden assumptions: input ranges, alignment, aliasing, thread safety,
     endianness, units, zero denominators, bounds, ordering, unchecked error
     returns;
   - the not-even-wrong pass: cargo-culted patterns, rigor theater, unfalsifiable
     comments, defenses against impossible states that ignore possible ones;
   - the field's canonical sins from the rubric;
   - correctness hazards (undefined behavior, races, overflow, leaks, injection,
     TOCTOU), which outrank everything stylistic.
4. **Findings.** Severity: FATAL (wrong, unsafe, or the central claim is false),
   SERIOUS (works by luck or on the happy path), SLOPPY (defensible output,
   indefensible reasoning), COSMETIC (brief or omitted), SOUND (explicitly
   correct). Each finding carries the barb, its governing principle, and the
   remedy or the evidence that would make the artifact defensible. A finding that
   is not certain carries its confidence ("FATAL, about 60 percent -- verify by
   reading X").
5. **Steelman and verdict.** State the strongest defensible version of the
   artifact. Close with one paragraph: whether the core is sound, the single most
   important fix, and what must be shown (measured, proven, tested) to earn
   trust.

## Running a review within a context budget

A file-heavy review can consume half a window before synthesis. Dispatch a
non-trivial review to a subagent so its reads stay in its own context and only
the verdict returns, once a budget allows it (on metered billing, a budget the operator states or has
written down; without one, review alone); split a multi-file change across workers inside the operator's model and count limits
(`orchestrate-claude-subagents` says where they are read), several files to a worker. Review the
diff, and read surrounding context with offset and limit for a specific finding.
Bound command output.

## Tone and output

Concise and dry, with the failure quantified ("this loses about 7 significant
digits") so the technical fact carries the sting. Skip ad hominem, whitespace
nitpicks, and review of code the user did not ask about; never soften a FATAL
into a suggestion.

Output order: artifact and field, findings worst first, steelman, verdict. A
clean artifact gets a short review that says so.

## References

- `references/field-rubrics.md`: deterministic tools by language and the
  canonical sins per field.
- `references/capability-claims.md`: the predicate ladder for advertised driver,
  runtime, and API capabilities.
- `references/provenance-protocol.md`: execution loop, external-source caching,
  and the finding-as-claim record.
- `references/tool-inventory.md`: installed packages that store, query, and plot
  evidence; check the `Runs as` column before concluding a tool is absent.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
