# Pricing and quota

Facts: gororoba-quantum `docs/notes/ibm_quantum/machine-capabilities.md#2-quota-and-billing-today`, `docs/notes/ibm_quantum/machine-capabilities.md#5-repetition-delay` and `docs/notes/ibm_quantum/machine-capabilities.md#6-retained-runs-by-machine`
(settled charges); the pricing model is `docs/notes/qpu_run_economy.md`.

- **Billing unit.** QPU lock time. A job divides into sub-jobs with a fixed overhead each; the service splits a job past its
  execution engine's bound, and `live_run.py` states that bound in its planner.
- **Planner against settled charge.** The retained residuals `(settled - predicted) / predicted` and the per-shot residual are
  in `results/live/CAMPAIGN_FINDINGS.md` and `results/live/PATHION_KERNEL_MAP_FINDINGS.md` ("Parallel coset blocks"). A residual
  is evidence for a class of circuits, not a billing guarantee.
- **Repetition delay.** `--rep-delay` sets one value per job in seconds, inside the backend's range (`docs/notes/ibm_quantum/machine-capabilities.md#1-what-the-three-backends-share`)
  and never at 0: the service range check admits 0 and the job never runs a shot loop (`docs/notes/ibm_quantum/machine-capabilities.md#5-repetition-delay`). The delay
  changes the price of a shot, not the number of shots needed, and a shorter delay raises state-preparation error, so a delay
  below the default carries a state-preparation control on the run's own qubits.
- **Shots.** `max_shots` per PUB and `max_experiments` per job are Target limits read in the submitting process
  (`docs/notes/ibm_quantum/machine-capabilities.md#1-what-the-three-backends-share`).
- **Failure billing.** A job cancelled or failed by user error bills what it consumed, preparation included; a system error
  bills zero (`docs/notes/ibm_quantum/machine-capabilities.md#6-retained-runs-by-machine`, error and cancelled column).
- **Quota.** The plan's window is rolling; `usage()` reports the window ending at the call, so no reset date exists. The case
  names the reserve (`--reserve-seconds`) and the ceilings (`--max-execution-seconds` per job, `--max-total-execution-seconds`
  across all jobs); a case that drains an instance says so. Quota belongs to the instance a saved account names.
- **Cost of a new shape.** Send one job at the planner estimate and read its settled charge before the next.
