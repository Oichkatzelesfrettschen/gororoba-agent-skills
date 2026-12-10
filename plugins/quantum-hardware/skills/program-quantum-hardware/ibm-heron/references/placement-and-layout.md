# Placement, layout and exclusion

Facts: gororoba-quantum `docs/notes/ibm_quantum/machine-capabilities.md#3-fresh-read-per-machine` and `docs/notes/ibm_quantum/machine-capabilities.md#7-what-we-can-program`.

- **Healthy set.** The reported `faulty_qubits` and `faulty_gates` can read empty because no row carries the vendor `operational`
  flag, while the Target carries qubits with `sx` error exactly 1.0 and couplers with `cz` error exactly 1.0, a sentinel. A part
  counts as dead on the vendor flag, the 1.0 sentinel or a missing T1 or T2 (the repository's rule; the health block of
  `scripts/heron_target_snapshot.py`, counts in `docs/notes/ibm_quantum/machine-capabilities.md#3-fresh-read-per-machine`). A layout
  excludes them (`--exclude-qubits BACKEND:Q[,Q|A-B...]`) from the same-day read and reads the usable components, not the qubit count.
- **Readout outliers.** Qubits above the case's readout-error ceiling stay out of a witness's data path; a layout that must use
  one reads its in-job assignment. The outlier set rotates with the calibration, so it comes from the same-day read.
- **Planner.** Each plan refreshes the backends once, removes degraded qubits and couplers from the routing Target, ranks seeded
  candidates by gate, readout, duration and coherence, and draws replicas from one placement pool so corresponding members fuse
  onto disjoint hardware. `--replica-floor` and `--max-replicas` bound the pool (defaults in `live_run.py --help`).
- **Pins.** `--pin-layout BACKEND:Q,Q,...[/Q,Q,...]` places logical qubit i on the i-th physical qubit with no replica search and
  takes further paths as one replica each. A pinned case documents why the planner's choice was overridden.
- **Corner of ibm_kingston.** The corner qubits carried a readout fault the calibration omitted
  (`results/live/ZERO_DIVISOR_AND_CORNER_FINDINGS.md`); [devices.md](devices.md) ("ibm_kingston") names the exclusion rule.
- **Approved record.** The submit compares the fresh plan with the approved record by calibration value, for the backend, layout,
  replica placement, execution circuits, capabilities, exclusions and used values. A change writes `approval_required` and sends
  nothing (`docs/notes/ibm_quantum/qpu-submission.md#qpu-time-calibration-and-submission-mechanics`).
