# Provenance protocol

Procedure for turning a claim into retained, replayable evidence. SKILL.md
holds the decision rules; this file holds the execution loop, the external
source protocol, and the finding record.

## Execution loop

Repeat per claim, in PR-sized batches that each end with the full repo gate
passing:

1. Identify one claim and its current status.
2. Create or extend the source index document the repo uses for external
   authority.
3. Cache the minimal set of primary sources (protocol below).
4. Record provenance in the repo's registry: hash, size, access date, URL.
5. Implement the narrowest offline check: a unit test for a small invariant, a
   verifier over a cached artifact's schema or hash, or a deterministic
   generator paired with a verifier.
6. Update the claim row (where stated, status, what would verify or refute) and
   the task tracker.
7. Run the full gate and stop on failures.

Tests stay offline: network fetches live in scripts, never in tests.

## External-source protocol

- Prefer the primary publisher, official documentation, or an archival preprint
  host; download, where the operator allows network use, to a deterministic filename under the repo's external-data
  root.
- Create a text sidecar where possible (extracted text for a PDF) so offline
  checks can grep the content.
- Record hash, size, access date, URL, and notes in the machine provenance
  registry; reference cached paths from the claim documents.
- A blocked source (403, captcha, paywall) still yields evidence: cache a trace
  artifact (landing page, error page, or dated note), record the block in the
  source index, and try an archival or institutional mirror before giving up.
- Commit a large opaque binary only where repo policy allows it; fetch only what
  the source permits.
- Wire two verifiers: every cached file appears in the registry, and every index
  entry references an existing cached path.

## Finding as a claim object

A finding states one bounded claim, its falsifier, and its evidence chain. A
falsified claim stays in the tree, linked from the claim that replaced it; the
lifecycle directories belong to each repo.
