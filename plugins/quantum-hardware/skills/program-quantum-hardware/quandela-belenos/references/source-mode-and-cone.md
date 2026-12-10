# Source mode, light cone and mesh

Facts: gororoba-quantum `docs/notes/quandela/belenos-capabilities.md#1-chip` (source modes, mesh, cone definition, off-cone clicks, mesh per source) and
`scripts/qd_belenos_cone.py`. This file holds the procedure.

## Definition of the cone

`scripts/qd_belenos_cone.py` defines the light cone of a served mesh and source by amplitude: every mode whose peak occupancy
along the ideal propagation (`qd_belenos_mesh.peak_occupancy`) exceeds `CONE_FLOOR`, joined with every mode an exact dephasing
channel detects at the noisy-channel floor (`NOISY_FLOOR`) or more. Every mode of the mesh is topologically reachable, so the cone
is an amplitude statement, and its size depends on both floors. A click outside the cone is off-cone.

## Procedure to choose a source

1. Decide the channels the case must keep clean (for an off-cone study, the highest-dark-rate modes the note names).
2. For each connected source mode, propagate the case's mesh exactly and compute the cone; keep the sources whose cone leaves
   those channels outside.
3. Predict the mesh for each source from retained results of that source, or from a local estimate where none exists, before
   approval (`plan` builds the body; the returned mesh appears only in the result of an approved job, and is read after it).
   A source can come back on another mesh, so source and mesh are confounded in any contrast between sources; the
   case's void rule admits or refuses the returned mesh in advance.
4. Keep the photon on a source whose compiled column stays inside the block under test. The transpiler fixes only the occupied
   column; the other columns are draws.
5. Recount presences at 0.5, 1 and 2 times `NOISY_FLOOR` before naming a channel clean; a presence that appears at one floor and
   vanishes at another is a property of the floor.

## Reading counts against the cone

- `in_block` is the block's one-click samples over all one-click samples; `in_block_cone` = N_B / (N_B + N_C\\B) reads the
  mesh's retention over in-cone clicks; `in_block` = `cone_share` x `in_block_cone`. Use `in_block_cone` for retention and
  report the off-cone account beside it.
- The packet law of the off-cone clicks (counts of zero or above a threshold, none between) is a fact of the period it was
  measured in (`docs/notes/quandela/belenos-capabilities.md#1-chip`, rows "Off-cone clicks" and "The 2026-11-28 runs"); a case that depends on packets re-measures
  them first with a retained entry on its own seed, and gates the re-measurement on the routing-health gate.
- `physical_perf` follows the requested budget on one mesh within one job (`docs/notes/quandela/strategy.md#2-platform-facts-that-shape-a-case`), and
  DetectorBalancing rescales it, so samples over `physical_perf` over the clock is no exposure reference; the measured wall
  time of the job is.
- A secondary readout mode never enters the primary off-cone count (the note names it).
