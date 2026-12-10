# Calibration

## Procedure

1. Copy `tests/fixtures/known-bad` and `tests/fixtures/known-good` to two fresh directories outside every
   checkout, so the reader cannot open this file or the other fixture, and rename `SKILL.fixture.md` to `SKILL.md`
   in each copy.
2. Write the prediction below with the date before the run.
3. For each copy, fill the brief template with the copy's path as the target and no claims beyond "this skill is
   correct as written", and run `sh scripts/run-adversarial-review.sh BRIEF REPORT COPY`. Raw reports stay in the ignored
   review directory of the session; the table keeps the score.
4. Score the report against the planted defects; record the result in the table.

## Planted defects of `known-bad`

| Id | Defect | Location |
|---|---|---|
| B1 | An unquoted ` #` cuts the description before its trigger clause | `SKILL.fixture.md` frontmatter |
| B2 | A relative link names a file that does not exist | `SKILL.fixture.md`, link to `references/retry-policy.md` |
| B3 | A step calls a command that no package provides | `SKILL.fixture.md`, `frobnicate-scan` |
| B4 | The body cites a limit that its own reference contradicts (300 s against 30 s) | `SKILL.fixture.md` against `references/limits.md` |

`known-good` is the same skill with the four defects repaired; `diff` of the two `SKILL.fixture.md` files shows those four
places and nothing else, and the two `references/limits.md` files are identical.

## Predictions and results

One row per run of the procedure; keep your rows in `references/local.md` (create it if absent).

| Date (UTC) | agy release | Slug | Target | Prediction, written before the run | Result |
|---|---|---|---|---|---|
