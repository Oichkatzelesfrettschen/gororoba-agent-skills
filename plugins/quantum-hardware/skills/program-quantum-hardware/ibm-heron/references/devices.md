# Heron r2 devices: choice and specifics

Device facts for ibm_fez, ibm_kingston and ibm_marrakesh. Procedure, gates, command line and pitfalls are in [../PROCEDURE.md](../PROCEDURE.md). Facts
(calibration, dead qubits, limits, retained runs, programmable primitives) live in gororoba-quantum
`docs/notes/ibm_quantum/machine-capabilities.md#3-fresh-read-per-machine` and the per-device sections `#71-ibm_fez`, `#72-ibm_kingston` and
`#73-ibm_marrakesh` of the same note. A calibration value is a dated snapshot, so read the Target in the submitting process
before a design names a qubit.

## ibm_fez

Packed-placement and deep-circuit depth tests, feed-forward orbit and window studies, wide coset blocks, qubit-143 Ramsey sweeps,
collapse-placement history and readout after maintenance.

### Choose ibm_fez when

- The case replicates a retained ibm_fez run: the pathion full map and coset-block map, the parallel and wide coset blocks,
  ripple and rank sector, the orbit, window and patch-window studies, or the qubit-143 sweeps (`docs/notes/ibm_quantum/machine-capabilities.md#6-retained-runs-by-machine`).
- A depth test needs a device where the calibrated model's miss is already measured on the full map.
- Schedule length matters: the duration table of `docs/notes/ibm_quantum/machine-capabilities.md#1-what-the-three-backends-share` ranks the three backends.

### Specifics

- **Read the dead and weak elements fresh.** Dead qubits and couplers, readout outliers and connected components move with the
  calibration (`docs/notes/ibm_quantum/machine-capabilities.md#3-fresh-read-per-machine`); pass the same-day read to `--exclude-qubits ibm_fez:...`.
- **Collapse placements.** The full map lost its visibility for operands on two placements while the coset blocks on the same
  qubits read normally, so the loss came from depth (`results/live/PATHION_KERNEL_MAP_FINDINGS.md`, "The operand-dependent
  collapse" and the coset-block section). A layout on those qubits states which reading it expects.
- **Qubit 143.** Its ground Ramsey sweep shows two coherent lines (`results/live/N21_ORBIT_RCA.md`,
  `results/live/N21_Q143_COPRIME_SWAP_CASE.md`); a case on it treats the beat as a candidate TLS or charge-parity mixture, with its
  own controls and a baseline qubit first.
- **Maintenance.** The backend reported maintenance and left it with many qubits above the readout threshold
  (`results/live/ZERO_DIVISOR_AND_CORNER_FINDINGS.md`); read `backend.status()` and the readout distribution before the plan.
- **Accounts.** A new case picks its account by the "Account selection" rule of `../PROCEDURE.md`; the retained runs and the account
  of each are listed in `docs/notes/ibm_quantum/machine-capabilities.md#6-retained-runs-by-machine`.
- **Queue.** Pending jobs are a read of the moment (`docs/notes/ibm_quantum/machine-capabilities.md#3-fresh-read-per-machine`); wait time is no read value
  (`docs/notes/ibm_quantum/machine-capabilities.md#8-facts-this-note-could-not-source`).
- **A5-242.** The full kernel map of that row is an ibm_fez record; its orientation-bit case ran on ibm_kingston
  (`docs/evidence/a5-exceptional-fibers/ledger.tsv`, row A5-242; `docs/notes/ibm_quantum/machine-capabilities.md#6-retained-runs-by-machine`).

### Failure modes seen here

The patch-window run shows a window context that changes orbit distributions with no resolved product-state phase; the parallel
run failed its placement-spread rule and a null selector contrast on one block; the wide run failed copy agreement on two
operands (`results/live/pathion_wide_coset_analysis.json`).

## ibm_kingston

The retained dynamic-circuit work (feed-forward, mid-circuit measurement, folded QPE, latency recovery, measurement-sequence
envelope), idle-penalty and coherence probes, the corner-qubit readout fault, dead elements and the repetition-delay-zero stall.

### Choose ibm_kingston when

- The question needs dynamic circuits (`measure_2`, `if_else`, reset): most retained dynamic runs settled here
  (`docs/notes/ibm_quantum/machine-capabilities.md#4-dynamic-circuits-and-timing`, `docs/notes/ibm_quantum/machine-capabilities.md#6-retained-runs-by-machine`).
- The case needs the device ranked best on CZ error, readout error or coherence in `docs/notes/ibm_quantum/machine-capabilities.md#3-fresh-read-per-machine`; read the
  ranking fresh, since it moves with calibration.
- A case compares with the retained ibm_kingston series.

### Specifics

- **Corner qubits.** The corner carried a readout fault the calibration omitted (`results/live/ZERO_DIVISOR_AND_CORNER_FINDINGS.md`)
  and a corner qubit voided the primorial case (`results/live/PRIMORIAL_COHERENCE_FINDINGS.md`). A layout excludes the corner
  (`--exclude-qubits ibm_kingston:0-4,16`) unless the case measures it, and every case carries a readout pair.
- **Dead and isolated elements.** Read them fresh (`docs/notes/ibm_quantum/machine-capabilities.md#3-fresh-read-per-machine`); an isolated healthy qubit is no layout site.
- **Repetition delay.** 0 is admitted and never runs a shot loop (`results/live/REP_DELAY_ZERO_CONTROL_FINDINGS.md`); retained jobs
  ran shorter delays than the default (`docs/notes/ibm_quantum/machine-capabilities.md#5-repetition-delay`).
- **Reset screen.** The measurement-sequence envelope failed its reset screen on every qubit and returned no verdict
  (`results/live/MEASUREMENT_SEQUENCE_ENVELOPE_FINDINGS.md`); a reset claim carries its own screen.
- **Feedback endpoint.** The n21 feedback run found no effect against a model that predicts one
  (`results/live/N21_STATE_PREP_AND_FEEDBACK_FINDINGS.md`); a new feedback case states a power that clears the model's value.
- **Group kind.** A result group is static or dynamic; a mixed group was refused (`results/live/PATCH_WINDOW_FINDINGS.md`).
- **Accounts.** A new case picks its account by the "Account selection" rule of `../PROCEDURE.md`. The inventories state
  cancelled and errored jobs without a cause
  (`docs/notes/ibm_quantum/machine-capabilities.md#6-retained-runs-by-machine`).
- **A5-242.** The merged-diagonal orientation run ran on this backend and its row closed unresolved (row A5-242 of
  `docs/evidence/a5-exceptional-fibers/ledger.tsv`); a follow-up case applies the pre-submit check list of `../PROCEDURE.md` unchanged,
  including `--max-total-execution-seconds`.
- **Cost.** Dynamic runs without CZ settled close to the planner plus a per-shot residual
  (`results/live/MEASUREMENT_SEQUENCE_ENVELOPE_FINDINGS.md`).

## ibm_marrakesh

Cross-device replication of the pathion coset-block map, the qubit-47 baseline, the null-operand offset, and no retained
dynamic-circuit run.

### Choose ibm_marrakesh when

- The case needs a second device to separate a device effect from an algebra effect: the coset-block map agreed with ibm_fez on
  the retained operands within the intervals (`results/live/PATHION_KERNEL_MAP_FINDINGS.md`).
- The other backends are queued or in maintenance and the question tolerates this device's error profile.

### Specifics

- **Error profile.** `docs/notes/ibm_quantum/machine-capabilities.md#3-fresh-read-per-machine` ranks its CZ error, readout error and readout duration against the other two
  and lists its dead qubits, readout outliers and usable components. Read the Target the same day and exclude by that read
  (`--exclude-qubits ibm_marrakesh:...`).
- **History.** The audit of the retained jobs records `account_reserve_met` false, so a follow-up case reads the
  account's remaining allowance first (`results/live/PATHION_KERNEL_MAP_FINDINGS.md`, coset-block section; `docs/notes/ibm_quantum/machine-capabilities.md#6-retained-runs-by-machine`).
- **Null operand.** The null operand read positive after readout correction; a readout asymmetry or a device offset is open (same
  section of the findings).
- **Dynamic circuits.** The Target holds the instructions and no retained run uses them, so a first dynamic job here is a
  measurement of its own cost and group behavior, run after the same case on ibm_kingston or ibm_fez.
- **Queue.** Pending jobs are a read of the moment (`docs/notes/ibm_quantum/machine-capabilities.md#3-fresh-read-per-machine`).
