# Pitfalls and incidents

Each rule names the record that taught it; the figures live in the records. Paths are under gororoba-quantum `results/live/`
unless stated.

| Pitfall | Record | Rule |
|---|---|---|
| Submit without `--max-total-execution-seconds` | the A5-242 submission of 2026-11-28 refused three times (the dry run had passed) | put it in the dry run flags; it is required for submission |
| Rerun after `approved_run.sh` exit 4 or 5 | the script comments on a spent approval | a job was sent; collect, never rerun |
| Repetition delay 0 | `REP_DELAY_ZERO_CONTROL_FINDINGS.md` | the service admits 0 and no shot loop runs; use the delay range's floor of the changelog (`docs/notes/ibm_quantum/machine-capabilities.md#5-repetition-delay`) |
| Error 1305 read as a stalled loop | same file | 1305 labels every ceiling cancellation; read the execution time |
| Mixed static and dynamic group | `PATCH_WINDOW_FINDINGS.md` | one result group holds one kind |
| Submitted case differs from the approved one | the approved-record comparison | a builder change after approval needs a fresh dry run and approval |
| Reported readout hides a fault | `ZERO_DIVISOR_AND_CORNER_FINDINGS.md`, `PRIMORIAL_COHERENCE_FINDINGS.md` | a readout pair in the job and a void rule in the case |
| Calibration moves between plan and run | `approval_required` records | `approved_run.sh` plans and submits back to back |
| Full map past the resolving depth | `PATHION_KERNEL_MAP_FINDINGS.md` | decompose into blocks before routing |
| Maintenance and readout after maintenance | `ZERO_DIVISOR_AND_CORNER_FINDINGS.md` | the planner skips such a backend; read `backend.status()` and the readout distribution |
| Quota arithmetic | `docs/notes/ibm_quantum/qpu-submission.md` | `usage()` reports a window ending at the call and includes failed jobs; read it in the submitting process |
| Credential leak | the records rule | a record holds the 12-hex digest only |
| Shot array order | `docs/notes/ibm_quantum/machine-capabilities.md` | circuits iterate column-wise over shots and PUB order is not guaranteed, so no lag statistic over adjacent shots measures inter-shot memory |
| A control that measures the simulator | the control rule | a control reads hardware readout, not the noise model |
| Twirling or error mitigation on fractional gates | `docs/notes/ibm_quantum/fractional-gates.md#when-not-to-use-fractional-gates` | unsupported; no retained run used fractional gates |
