# Perceval-native tools for Belenos

Three tools in gororoba-quantum put Perceval 1.3.1 and exqalibur 1.4.2 beside the repository's own Belenos code. The
repository's code stays authoritative for approval binding, digests and records; each native feature enters as an opt-in that a
record captures. No tool submits, creates or cancels a provider job. Source of every
number: gororoba-quantum `docs/notes/quandela/perceval-native-integration.md` (main since PR 1052, merged 2026-11-28). Interpreter: the Perceval
interpreter of `docs/PYTHON.md` ("Quandela"). Tests: `tests/scripts/test_qd_live_noise_sim.py`, `test_qd_perceval_crosscheck.py`,
`test_qd_offline_mitigation.py`, on constructed fixtures only. The retained records replay through the on-demand gates
`core-quandela-live-noise-sim-replay`, `core-quandela-perceval-crosscheck-replay` and `core-quandela-offline-mitigation-replay`
(each the script's `--check`; 8 s, 13 s and 2 s on a 32-thread machine), and `ci/runner_image_records.json` binds the three records,
written in the runner image byte-identical to the retained files.

## Noise simulation of retained runs: `scripts/qd_live_noise_sim.py`

```sh
"$PYTHON" scripts/qd_live_noise_sim.py --write OUT RUN... [--perfs PATH | --newest-catalogue RUNS_DIR]
"$PYTHON" scripts/qd_live_noise_sim.py --check OUT RUN...
"$PYTHON" scripts/qd_live_noise_sim.py --self-test
```

- Mechanism: per retained entry, build the served circuit from `computed_circuit` through `scripts/qd_native_circuit.py` (the
  repository's decoder: couplers and numeric phases, no Perceval deserializer), read `computed_input` as text, run `Processor("SLOS")`
  with threshold detectors, read the exact output distribution (no seed), and pass expected counts to
  `qd_belenos_cone.cell`, so `in_block_cone` and `tvd_cone_from_ideal` read exactly as the retained reading. One pool item per
  served entry (`read_entry` through `parallel.ordered_map`) carries every arm's distribution and cone reading.
- Arms: `ideal`; `noise` (`NoiseModel` with indistinguishability, g2 and transmittance from the run's `perfs_at_plan`);
  `noise_eff` (per-mode efficiency t_out / max t_out, a relative-weight reading); `noise_dark` (receipt dark counts as
  independent clicks per pulse); `noise_eff_dark`. Each arm runs with the served input and with the block's source mode,
  which removes a per-iteration `input_mode` switch.
- Measured (tvd 0.3 marks a collapsed entry): job-16 observed tvd 0.078 to 0.819, predicted 0 to 0.157; replay a3eb02eb
  observed 0.106 to 0.618, predicted 0 to 0.062; off-cone jobs 7b918f1c, 74edcf2e, 21baf895 observed 0.189 to 0.898, predicted
  0 to 0.062. Every arm reads `does_not_reproduce`. Mesh 29dc6ef8 at source mode 20: observed spread 0.742 (job-16) and
  0.512 (replay) against a predicted 0 to 0.001. Dark counts explain at most 69 of 1243 off-cone clicks in job-16.
- Reading: a figure-driven simulation is a function of (mesh, input, figures), so entries sharing both receive one
  prediction; no static source, detector or dark-count figure reproduces the routing collapse. Phase noise is open: Perceval's
  `NoiseModel(phase_error=...)`, which the arms omit, reaches tvd 0.477 at 0.5 rad and 0.603 at 1.0 rad (PR 1052 red team,
  computed). In job-16 the collapse sits on entries 0 and 1 (mesh 29dc6ef8) and clears at the first mesh change (entry 2). The simulated `global_perf` differs from the
  served `physical_perf` by 0.31 to 0.95 within job-16, so detection efficiency varies per entry beyond the published figures.
- Use: run it on every new Belenos run before analysis; an entry the noise model cannot reach is a routing question
  ([source-mode-and-cone.md](source-mode-and-cone.md)), not a noise question.

## Native cross-checks: `scripts/qd_perceval_crosscheck.py`

```sh
"$PYTHON" scripts/qd_perceval_crosscheck.py (--write OUT RUN... | --check OUT RUN... | --self-test)
```

- `unitary`: `qd_belenos_mesh.unitary` equals `Circuit.compute_unitary()` on all 24 job-16 entries (5.3e-16 on entry 0),
  over 552 couplers, 574 phase shifters and 276 Mach-Zehnder cells.
- `optimizer`: `CircuitOptimizer(ntrials=1)` started from `qd_belenos_mesh.mesh_phases` (`first_guess`, no random start) returns
  fidelity 1.0, so a permuted `mesh_phases` order fails the check.
- `decomposition` (draws from Python's `random` on every call, `decomposition.py:111`; every call is seeded with value 0 of
  `docs/evidence/anu_qrng/draw-2026-11-28T081947Z.json`): the native triangle returns a 300-component circuit (error below 1e-6) for the 24-mode Fourier control and
  `None` for the served unitary; `allow_error=True` gives 294 components at error below 1e-2 from an unseeded retry, so the
  record keeps only the error class. The unitary row keeps `max_abs_difference_decade` (decade -16), which rounding hid. `qd_belenos_mesh.BlockFit` reaches the served unitary exactly.
- `cz`: Catalog `postprocessed cz` with `NoiseModel(indistinguishability=M)` succeeds with 1/9 for inputs 00, 01, 11 and
  (5 - 4M)/9 for 10 at M in 1, 0.8, 0.5, 0, so the rate ratio is 5 - 4M (the law of
  `ascella_cz_tomography_reference_case.rail_rate_ratio`); `heralded cz` succeeds with 2/27 at M = 1.

## Offline mitigations: `scripts/qd_offline_mitigation.py`

```sh
"$PYTHON" scripts/qd_offline_mitigation.py (--write OUT RUN... | --check OUT RUN... | --self-test) [--allow-server-default]
```

| Mitigation | Offline on retained counts | Reason |
|---|---|---|
| DetectorBalancing | yes, for a run with `mitigations: []` | one `probs` computation; detector model `specs.detector` at unit efficiency |
| PhotonRecycling | only for 3 or more ideal photons with n - 1 and n - 2 photon states | a function of the count distribution |
| DistinguishablePhotonMitigation | no; `dpm_overhead` prices it | its sub-computations with fewer photons are provider jobs |

- A run without the `mitigations` field carries the server default and is refused unless `--allow-server-default`, which
  the record then notes; only `[]` fixes the policy (`../PROCEDURE.md`, procedure step 6).
- DetectorBalancing at unit-efficiency threshold detectors is an identity on every threshold count, for any photon number
  (PR 1052 red team, proved), so it corrects nothing on Belenos until per-mode efficiencies are calibrated. On
  `bdsc_qualification` `tc-none-e1` PhotonRecycling is not applicable and DPM order 1 needs 2 sub-computations.
- The tool reads the policy from `job-body.json` (`payload.mitigations`), the bytes sent, by exact text comparison; it decodes
  nothing. The self-test and test seeds are values 1 to 3 of the same draw.

## Unseeded generators in Perceval 1.3.1

`probs_to_sample_count` draws from numpy's global generator; `seeded_counts` calls `perceval.random_seed(seed)` first and
takes the seed through `qrng_seeds.add_seed_argument`. `Matrix.random_unitary`, `CircuitOptimizer.optimize` without
`first_guess` and every `Circuit.decomposition` call are unseeded too; call them only after `perceval.random_seed` with a QRNG value.

## Safety

`perceval.serialization.deserialize` evaluates symbolic parameters through `sympy.S` (`_parameter_serialization.py:104`), so
never call it on service data (`raw/result.json`, `computed_circuit`); decode meshes with `scripts/qd_native_circuit.py`. The
merged tools call no Perceval deserializer on served data. `qd_platform.body_mitigations` still calls `deserialize` on the
mitigations string of a job body this repository built; treat a body of any other origin as service data.

## Open

- The replay and off-cone readings belong to the off-cone mechanisms case (PR 1038, on main); cite its retained record, not this
  note, for a reading.
- A seeded `CircuitOptimizer` fit of the 4-mode block against `BlockFit` needs a QRNG draw and a ledger row.
- Hypothesis from the tvd table: the collapse follows the iteration's `input_mode` switch; the discriminating check is the
  off-cone circuit run without a per-iteration `input_mode`, which needs a written case.
