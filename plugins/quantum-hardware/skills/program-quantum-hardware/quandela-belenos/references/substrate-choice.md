# Substrate choice

Three substrates answer different questions; a case names which one and why the cheaper one cannot. Costs and limits live in
gororoba-quantum `docs/notes/quandela/belenos-capabilities.md#3-timing-and-price-laws` and `docs/notes/quandela/belenos-capabilities.md#2-job-surface`.

| Substrate | Cost | Answers | Does not answer |
|---|---|---|---|
| Local Perceval SLOS (the pinned interpreter) | none | the ideal distribution of any circuit and input, unitarity checks, exact predictions, `estimate_required_shots` | the compiled mesh, heater error, detector behavior |
| `sim:belenos` | no QPU seconds, an approved case | the server's compilation of a case, serialization, the platform's default noise model | the QPU: a sim mesh does not predict an iterated QPU mesh |
| `sim:slos`, `sim:sampling` | no QPU seconds, an approved case | the server's exact or sampled boson sampling | the chip |
| `qpu:belenos` | QPU seconds of the month, an approved case | the device: compiled mesh, heaters, detectors, source, per-seed variance | anything an exact computation settles |

## Rules

- Run every ideal prediction locally first; a construction error found on the chip costs seconds of the month and a calibration state.
- A `sim:*` job is a provider job: name it in the written case and wait for approval.
- A sim prediction of a QPU number sends the QPU's noise model or is recomputed locally; the sim's default noise differs from the
  live QPU figures.
- `qpu:ascella` shares the runner, the 600 seconds of the month and the mitigations, with its own mesh, limits and gates
  (`docs/notes/quandela/platform-specifications.md`, the cost runbook); do not copy a Belenos mesh finding to Ascella without a run.
- A system `python3` lacks Perceval; use the isolated Quandela environment of `docs/PYTHON.md` and
  `docs/notes/providers.md`, and read the token from the file `QUANDELA_TOKEN_FILE` names.
