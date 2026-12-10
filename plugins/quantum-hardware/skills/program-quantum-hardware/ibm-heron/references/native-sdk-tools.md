# Native Qiskit and runtime features: offline comparison tools

Four tools in gororoba-quantum compare a native IBM feature with the unchanged submission path. Each runs offline, sends no
job, needs no approval, and changes no default of `live_run.py` or `approved_run.sh`. A native feature reaches hardware only
as an opt-in inside a written case, with a control on the same placement, and the approved record captures it. Source of every
number below: gororoba-quantum `docs/notes/ibm_quantum/native-sdk-opt-ins.md` (main since PR 1054, merged
2026-11-28); every value is a one-run local measurement on qiskit 2.6.2, qiskit-ibm-runtime 0.51.0 and qiskit-aer
0.18.2, never a hardware result.

## Stretch (Qiskit 2.6.2)

- Present: `QuantumCircuit.add_stretch`, a `Delay` whose duration is a `Stretch` or an `expr` Duration expression
  (`expr.mul`, `expr.add`, `Duration.dt`), and a transpile against the Heron Target that keeps the delay symbolic.
- Check: `tests/test_qiskit_stretch_support.py`. The open work of `gororoba_quantum/QPU_EXECUTION_ROADMAP.md` item 3 is the
  echo design and its evidence, not client support.

## Dynamical decoupling: `scripts/ibm_dd_compare.py`

```sh
"$PYTHON" scripts/ibm_dd_compare.py --group NAME --backend fake:fez|fake:kingston|fake:marrakesh|live:ibm_X \
  [--sequences XX XpXm XY4] [--shots N] [--detuning-hz F] [--layout Q ...] [--out FILE] \
  --seed-transpiler qrng:DRAWFILE#I --seed-simulator qrng:DRAWFILE#J
"$PYTHON" scripts/ibm_dd_compare.py --self-test
```

- Mechanism: one ISA compile per member, scheduled as late as possible; the baseline pads idles with delays (what the
  service plays), each DD arm runs the runtime's own pass manager
  (`qiskit_ibm_runtime.executor.dynamical_decoupling.generate_dd_pass_manager`) on the same idle windows. Both arms simulate on
  `live_run.noise_simulator`'s density-matrix model. Control flow is refused, as the runtime refuses DD there.
- Reading: on this circuit and placement the memoryless T1 and T2 model charges DD its pulse error and credits it nothing. The
  rule is fixture-specific: pulses can change how long a qubit sits excited, and an Aer thermal-relaxation control (80 us idle,
  T1 100 us) moved excited-state survival from 0.449 to 0.719 under XX (PR 1054 review, computed). `--detuning-hz` adds a quasi-static Z detuning, a model input the report labels.
- Uncertainty: the delta-method standard error of total variation under the multinomial covariance (0.007 at tvd 0.276
  and 4000 shots; the first version reported 0.005). `--out` writes `seed_source` with a `qrng_seeds.seed_record` entry for each
  seed flag, so a saved report names its draw files and indices.
- Measured (`design_a_1_2`, fake_fez, 4000 shots): total variation to ideal 0.0707 baseline against
  0.0800 XX, 0.0813 XpXm, 0.0720 XY4 under memoryless noise; at a modeled 78.125 kHz detuning 0.2760 against 0.0825, 0.0845,
  0.0873.
- Decision: whether a placed qubit carries such a detuning is a hardware question; the retained idle-schedule runs
  (`docs/evidence/local_idle_padding/`) are the matching data. `--backend live:NAME` (a free calibration read through
  `take_snapshot`) is written and not yet run.
- Submission: `live_run.py --dd XX|XpXm|XY4` applies DD to static batches only, and the approved record carries the policy
  (`../PROCEDURE.md`, "Error suppression and gate sets").

## Fractional gates: `scripts/ibm_fractional_compare.py`

```sh
"$PYTHON" scripts/ibm_fractional_compare.py --backend ibm_fez|ibm_kingston|ibm_marrakesh --seed-transpiler qrng:DRAWFILE#I \
  [--placement independent|shared] [--snapshot FILE] [--out FILE]
```

- Mechanism: builds the standard and the fractional Target from `docs/evidence/heron_platform/targets.json` (no network) and
  compiles five Heron multiprogramming circuits for both; reports 2q counts, critical-path duration, the budget
  -sum log(1 - e) over gates with a Target error, control-flow blocks included (a ranking, not a fidelity), and every rzz
  outside (0, pi/2], checked inside blocks too. The report records the seed and both layouts; `--placement shared` gives the
  fractional arm the standard arm's layout, the only placement that attributes a gain to the gate basis. One pool item per
  circuit keeps both arms in order; on the five circuits the pool is neutral (1.92 s against 2.07 s serial on a 32-thread machine).
- Measured (ibm_fez, calibration 2026-10-14, one unseeded compile per arm; layouts differ between arms, and a rerun reversed
  the k5 row to 56 -> 68 and 1.139, so a gain is attributable to the gate basis only on a shared placement with the seed
  recorded; this table predates the block-aware budget, so the Steane row omits its seven conditional x gates; rerun with
  `--placement shared` before citing a ratio):

| Circuit | CZ-basis 2q | fractional 2q | duration ratio | budget ratio |
|---|---|---|---|---|
| k5 LCU zero-product witness | 68 | 56 | 0.787 | 0.729 |
| k10 Steane Z syndrome patch (control flow) | 36 | 36 | n/a | 0.962 |
| k2 Bell delay probe | 2 | 2 | 1.000 | 1.000 |
| k7 sedenion associator witness | 721 | 651 (451 cz, 200 rzz) | 0.827 | 0.938 |
| Ising rzz and rx chain (6 qubits, 3 steps) | 30 | 15 rzz | 0.724 | 0.446 |

- Decision: the Ising chain is the workload fractional gates serve; k7 gains through 200 rzz and rx, k2 not at all. The runtime refuses Pauli twirling, PEC and PEA on fractional circuits (TREX stays supported) and rejects an rzz
  outside (0, pi/2]; `live_run.py` has no fractional flag, so a first hardware use is a new construction with its own case
  and a `cz` control.
- A heron-algorithm transpile (2026-11-28, scratch) found fractional rzz cuts 2q gates by 13 to 18 percent on continuous-angle
  Trotter steps and changes nothing on Clifford or RCCX ladders (a scratch transpile against the live ibm_kingston Target, unretained).

## EstimatorV2 resilience: `scripts/ibm_resilience_local_check.py`

```sh
"$PYTHON" scripts/ibm_resilience_local_check.py --backend fake:fez [--shots N] [--out FILE] \
  --seed-transpiler qrng:DRAWFILE#I --seed-simulator qrng:DRAWFILE#J
```

- `--out` writes `seed_source` for both seed flags, as the DD tool does. The report keeps folding scope, fit assumptions and
  the scheduled-duration ratio as separate fields (`repetition_delay_included`: false).
- Where expectation values arise: the repository submits Sampler jobs and forms <Z> from counts
  (`experiments.z_expectation`, `odr_p1`); its own readout correction is `live_run.readout_corrected` plus the mirror-twin
  ratio of `odr_p1`.
- Native options: runtime 0.50 and later move resilience to the client Estimator (`ResilienceOptions`: `measure_mitigation`,
  `zne_mitigation` with noise factors (1, 3, 5), exponential and linear extrapolators, `pec_mitigation`); the server-side
  `EstimatorV2` is deprecated. An Estimator PUB needs observables in place of counts, drops shot-level records, and
  multiplies quantum time by the noise-factor sum.
- Measured (`design_a_1_2`, ideal <Z> = -1, 20000 shots per factor, fake_fez noise): raw -0.8482, -0.6065, -0.4386 at
  factors 1, 3, 5; exponential extrapolation -0.9984 raw, -1.0067 readout-corrected; linear -0.9383 raw. The 7.09 ratio sums
  scheduled circuit durations and omits the repetition delay the planner charges. Folding leaves the final readout channel
  unfolded, so an exact exponential gate attenuation extrapolates to -0.9266 behind a fixed readout channel (PR 1054 review).
- Decision: keep resilience out of the approved paths. The first candidate is a static <Z> row with quota to spare, as a
  written case pairing a mitigated and an unmitigated arm at equal total charge; ZNE assumes memoryless noise, which a
  drifting device can break.

## Cross-vendor pointers

IQM's native compile, readout inversion and request-byte comparison: procedure [iqm-garnet](../../iqm-garnet/PROCEDURE.md). Perceval's noise simulation,
cross-checks and offline mitigations: procedure [quandela-belenos](../../quandela-belenos/PROCEDURE.md), its references/perceval-native-tools.md. Interpreters:
gororoba-quantum `docs/PYTHON.md` ("Native SDK tools").
