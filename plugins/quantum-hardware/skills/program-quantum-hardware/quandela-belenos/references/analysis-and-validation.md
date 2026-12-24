# Analysis and validation

Facts and thresholds: gororoba-quantum `docs/notes/quandela/belenos-capabilities.md` and the analysis scripts named below; this file holds the order of checks.

## Before any statistic

1. `qd_records.validate_run` accepts the run (cases, receipt, body digest, result, usage); an analyzer that refuses on failure is
   correct. It also requires the collection's `architecture_source` to equal the plan's (PR 1038).
2. Every iteration is counted: `results_list` has as many entries as the case has settings. A cut run holds fewer and the shared
   cone reader refuses it.
3. Shots used equal the request; duration sits inside the case's own margin of the job limit; each entry's `computed_input` is the
   photon on the setting's mode; the returned mesh digests are the design's, or the case's void rule decides.
4. Coupler states (PR 1038): `couplers_checked` "live-match" or "unread" admits the run and "live-differ" refuses it;
   `compiled_couplers_checked` "match" admits it and "differ" refuses it; a carried architecture fixes the server's compile
   model only (`docs/notes/quandela/belenos-capabilities.md#4-the-runner-and-its-checks`, rows `live_architecture` and `collect`).
5. **Routing-health gate** (`docs/notes/quandela/belenos-capabilities.md#1-chip`, row "Routing-health gate"; code `scripts/belenos_offcone_mechanisms_analyze.py`,
   function `routing_gate`, PR 1038): the median `in_block_cone` and `tvd_cone_from_ideal` of the job's valid source-20
   entries against the retained baseline envelope. A failing job reads "routing collapsed, mechanisms unread" and carries no
   mechanism verdict. A mesh the baseline never served has no gate; say so.
6. The rise of `duration_seconds` in `qd_usage` equals the `duration` of the job (`docs/runbooks/quandela-credit-optimization.md#the-free-plan-in-seconds`); a departure is a change in the rule.

## Rules of analysis

- Compute every model on the mesh the iteration returned, with the run's own couplers; a refreshed catalogue never changes a
  retained analysis.
- One-photon block: report `in_block`, `in_block_cone`, `cone_share` and the label share, each with a Wilson 95 % interval;
  `in_block_cone` counts the block's dilation modes as retained, so a transformation that moves light onto them reads as success.
- Weight each mode's probability by `t_out` before comparing histograms with a model.
- Dark counts: the receipt's per-mode rate times the setting's share of the wall time, capped by the mode's lowest click
  fraction; the receipt rate does not describe off-cone clicks, so the cone reading is the model-free statistic.
- Error-class scans (dephasing, heater gain, crosstalk, misroute) fit by the chi-square and TVD-to-shot-floor rules of
  `docs/notes/quandela/strategy.md#5-analysis-rules`.
- Two-photon block: with `min_detected_photons` 2 the observable is the conditional label fraction under the g2 read at plan; a
  two-mode HOM job carries no visibility.
- Mitigated counts are corrected estimates regenerated with Gaussian noise from an unseeded generator
  (`probs_to_sample_count`); no Bernoulli interval applies to them.
- Presence of an off-cone channel is a threshold of the case, not a law. Recount at 0.5, 1 and 2 times `NOISY_FLOOR`
  (cone-floor sensitivity) and, where every entry of every arm reaches the threshold, compare raw clicks (continuous click
  contrast) because the binary indicator saturates (`docs/notes/quandela/belenos-capabilities.md#1-chip`).
- A contrast between mitigation arms, sources or levels reads only on jobs that pass the routing-health gate and that share a
  returned mesh; source and mesh are confounded otherwise.

## Claims

- Record the prediction before the run; a deviation is the finding. State the evidence class beside each reading, and say
  what a null result excludes and what it leaves open.
- A post hoc addition (a gate, a recount, a contrast added after the runs were read) is labeled post hoc and outside the
  preregistered layer.
- The preregistered readings come from the frozen `cases.json`; an analyst choice the case leaves open is listed in the script
  docstring.
- A verdict word that the gate withholds (for example "balancing falsified" or "episodes") is not written. The 2026-11-28
  withdrawal is the worked example (`docs/notes/quandela/belenos-capabilities.md#1-chip`, row "The 2026-11-28 runs").
- Replay gates recompute the analysis record from the retained runs; a changed record lands in the same change as its gate.
