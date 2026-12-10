# Pitfalls and incidents

Paths are under gororoba-quantum; the figures live in `docs/notes/quantum_inspire/tuna-17.md` and the cited notes.

| Pitfall | Record | Rule |
|---|---|---|
| Submitting while the device calibrates | `docs/notes/quantum_inspire/tuna-17.md#cost-queue-and-pause`, `docs/notes/quantum_inspire/tuna17-characterization-2026-11-16.md`, `tuna17-interleaved-submit-gate.md` | the gate admits `idle` or `executing` with the own queue empty and refuses `calibrating` |
| One readout calibration per series | `docs/notes/quantum_inspire/tuna-17.md#readout-calibration-drift` | each batch carries its own readout pair |
| Readout read once, assumed stable | `docs/notes/quantum_inspire/tuna-17.md#readout-calibration-drift` | a drift rule stops the series; a covariate rule keeps it |
| A contrast against zero | `docs/notes/quantum_inspire/tuna-17.md#kernel-cancellation-probe` | the decision reads the difference from a matched control |
| The all-excited readout applied to an isolated witness | `docs/notes/quantum_inspire/tuna-17.md#readout-context` | correct with the isolated rate for a witness beside idle neighbors |
| The 50 Hz line | `docs/notes/quantum_inspire/tuna-17.md#shot-order-a-50-hz-line` | read the shot order; the mean averages the line's phase |
| Null selector offset | `docs/notes/quantum_inspire/tuna-17.md#further-measured-anomalies` | the null decision is against a matched arm |
| A deep circuit | `docs/notes/quantum_inspire/tuna-17.md#what-a-job-can-be-programmed-to-do` | blocks at the resolving depth at most |
| T1 as one exponential | `docs/notes/quantum_inspire/tuna-17.md#further-measured-anomalies` | a T1 claim carries the fit's lack-of-fit test |
| Interleaved against simultaneous drive | `docs/notes/quantum_inspire/tuna-17.md#further-measured-anomalies` | schedule effects need a crossed design |
| Dashboard against API | `docs/notes/quantum_inspire/tuna-17.md#further-measured-anomalies` | the gate reads the compute API's status and own-queue count; dashboards inform |
| Service-side failure | `docs/notes/quantum_inspire/tuna-17.md#further-measured-anomalies` | resubmit nothing automatically; the failure is the platform's and the case records it |
| Calibration datasource out | `docs/notes/quantum_inspire/tuna-17.md#the-device-today-read-2026-11-28` | no provider calibration enters a case; the case measures its own |
| Terms of use | `docs/notes/quantum_inspire/usage.md#what-the-provider-requires` | uploaded algorithms are open to QuTech; unpublished methods wait for the approver |
| A harness flush | `docs/notes/quantum_inspire/tuna-17.md#runner-and-account-rules` | process control reads the run directories |
| `--sanity` on the wrong tool | `qi_platform.py --help` lists six subcommands and no sanity flag | `--sanity` belongs to the per-series script |
| Bit order assumed | `docs/notes/quantum_inspire/setup.md#result-bit-order` | check with an asymmetric preparation; the Ry emulator reverses the order |
| Resubmitting after an uncertain enqueue | `qi_platform.py` `submit` refuses a directory holding `submission-state.json` | `reconcile` is read-only recovery |
