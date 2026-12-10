# Controls

## Paired controls

A control states a property, shows it on the record's input, and shows it failing on a mutant:

    control(property(input), not property(mutant), "name")

| Property | Mutant that fails for the named reason |
|---|---|
| tables equal the specification's | two tables swapped |
| an operator identity | one sign flipped in one table, and the identity evaluated on the flipped table |
| a kernel formula | an index from a module's leaf set, evaluated at a point with two nonzero coordinates |
| a relation that distinguishes a level | the same construction one level down |
| a nonscalar operator | comparison with the scalar the identity predicts, the scalar recomputed in the control |

Recorded ways a control passed for the wrong reason: an expected scalar typed as 75 where the value was 74; a
mutant index inside the same orbit at a single-axis point; a trailing `or True`; a pass flag that compared the
literal the mutation flipped; a fixture with identical rows in every block.

## Predictions

Write the expected outcome as a `require` before the first run. When it fails, read the rows: in one gororoba-quantum
record the failed requirement "the relations hold in dimension 32 only" exposed fifteen slices of dimension 64,
and the corrected statement separated two properties the first form had merged.

## Controls that show a result is special

- Tower: the same slice one level down and one level up.
- Genericity: the property on every axis, with the histogram of outcomes.
- Window statistics: overlap-free windows, permuted increments and a product-free baseline; a ratio of 2.41 fell
  to 1.13 without overlap while a permuted control scored 1.98.
- A statistical gate: simulate its null and read the realized rate; a nominal 5 percent gate admitted 14.65
  percent, and a slope bound read "redrawn" in 8.3 to 8.5 percent of null jobs.

## Certificates and independence

- A null space is checked by one exact product; a saturation by a colon equality; a rank by a lower bound and a
  matching upper bound from different computations.
- A second implementation imports nothing from the first and reads the same inputs; where a proof assistant
  holds the statement, Python, Lean and Rocq read identical integer inputs.
- A launcher returns the first nonzero status of its stages, and a stage writes `.part` and renames after its
  own validation.
