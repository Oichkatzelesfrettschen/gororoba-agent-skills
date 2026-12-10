# Native IQM client and tools: comparison and use

Source of every fact: gororoba-quantum `docs/notes/iqm/README.md` ("Qiskit", "MCP", "IQM OS 4.7 upgrade"), `docs/notes/iqm/os-4.7.md`,
`docs/notes/iqm/python-stack.md`, and, on main since PR 1054 (merged 2026-11-28), `docs/notes/iqm/native-sdk-comparison.md`,
`scripts/iqm_native_compile.py`, `scripts/iqm_rem_offline.py`, `scripts/iqm_transport_capture.py`, `tests/scripts/test_iqm_sdk_tools.py` and
`tests/scripts/test_iqm_wire_receipt.py`. The three tools run offline (`iqm_native_compile.py` and `iqm_transport_capture.py` import `iqm.*`, so they run under `iqm-python`; `iqm_rem_offline.py` imports none of it and runs under `$PYTHON`), send no request, need no approval and change no default of
the submitters. The repository's code stays authoritative for approval binding, digests and records; a native-compiled circuit is a new case
with a new digest.

## Client stack (IQM OS 4.7.0, iqm-client 36.0.0)

- The client constraints are `docs/notes/iqm/constraints-iqm-qccsw-4.7.0.txt`: iqm-client 36.0.0, iqm-data-definitions 3.1.0,
  iqm-exa-common 29.0.0, iqm-station-control-client 14.0.0, iqm-pulse 15.0.0, iqm-pulla 15.0.0, iqm-qaoa 3.0.0, iqm-qubit-selector 1.2.0,
  iqm-benchmarks 3.0.0, iqm-error-reduction-tools 0.3.0; Python 3.12 and 3.13 are supported. One installation packages that stack for Arch Linux as
  `iqm-resonance-stack` 4.7.0 (an example; elsewhere install the constraints file above with pip; interpreter `iqm-python`, the name gororoba-quantum's `docs/PYTHON.md` gives the IQM interpreter, as `gq-max` is its exploratory environment: substitute the interpreters you built from that page; 184 hash-pinned distributions, 22 offline tests in `test_iqm_stack.py`).
- Qiskit usage: `IQMProvider(BASE_URL, quantum_computer="garnet", token=ACCESS_TOKEN)`, `provider.get_backend()`,
  `transpile_to_IQM(circuit, backend, seed_transpiler=N)` (README "Qiskit"). The server base URL carries no QC name and no `:timeslot`
  suffix; the QC is a parameter (`garnet`, `emerald`, `sirius`, `garnet:mock`) and a name in the URL raises. Timeslot submission is
  `use_timeslot=True` on the job. A new seed passes through a QRNG draw (`AGENTS.md` "Seeds").
- `IQM_TOKENS_FILE` and `token=` are mutually exclusive in the client (it refuses both together), and the file reader rejects an
  opaque token (os-4.7.md, "iqm-client 36.0.0"; README "Account and credential").
- Fake backends: `iqm.qiskit_iqm.fake_backends` exports IQMFakeAdonis, IQMFakeAphrodite, IQMFakeApollo and IQMFakeDeneb;
  `IQMFakeGarnet` lives in `iqm.qiskit_iqm.fake_backends.fake_garnet` and is missing from the package's `__init__` (README "Qiskit").
- Target and transpile: the Target of all three QPUs holds `cz`, `delay`, `id`, `if_else`, `measure`, `r` and `reset`; a Bell circuit at
  optimization level 3 gives 3 `r`, 1 `cz` and 2 `measure` (Sirius adds 2 `move`). `measure_012` is absent from the Target. Since 4.7 the
  transpiler keeps final RZ gates (`remove_final_rzs` / `drop_final_rz` default False); Z-basis counts do not change. Every
  combination of final-RZ, barrier and MOVE handling has a scheduling plugin, and qubits without PRX leave the Target
  (README "IQM OS 4.7 upgrade"). On Sirius `transpile_to_IQM` inserts MOVE gates and a high optimization level can place single-qubit
  gates on the resonator, which the star QPU rejects; `IQMNaiveResonatorMoving` and the `move_routing*` plugins carry that routing.
- Removed in 4.7: `Pulla`, `IQMClient.submit_run_request`, `create_run_request` (on the client, the backend and the sampler). Use
  `IQMClient.submit_circuit_job` and `create_circuit_job_definition`; `RunRequest` survives as an alias of `CircuitJobDefinition`; `get_job`
  returns a `JobTracker`; pulse-level access moved into `IQMClient` (`get_standard_compiler`, `get_chip_label`, `get_chip_topology`,
  `get_calibration_set_stash`, `submit_playlist`); QIR import is `iqm_client.qir_utils`; the compiler package is `iqm.cpc`.
- Readout mitigation: `REMResults.mitigated_counts` became `mitigated_distributions` (quasi-probabilities); REMWorkflow reports the QPU
  job ids it submitted (so a REM run submits jobs and needs the same approval as any job).
- Resonance offers dynamical decoupling, heralding, active reset, readout error mitigation (iqm-error-reduction-tools `REMWorkflow`),
  Pauli twirling, classically controlled gates (`cc_prx`) and pulse-level access (README "Qiskit"). The repository's submitter posts only
  `circuits`, `shots`, `heralding_mode`, `active_reset_cycles` and `calibration_set_id` (`iqm_jobs.body_of`), so `dd_mode`, `dd_strategy`,
  the MOVE options and `qubit_mapping` take the server defaults in every retained job; a case that opts into one needs a builder
  change, a control without it, and its own approval. Retained cases use `heralding_mode: zeros` with `active_reset_cycles: 1`
  where they need a clean start (README "Reset").
- `cc_prx` applies the default prx when the stored bit is 1 and a wait of equal duration when it is 0 (`scripts/iqm_qet_ladder.py`
  docstring citing `docs/notes/iqm/docs/iqm-pulse/api/iqm.pulse.gates.conditional.CCPRX_Composite.md`).

## The three offline tools

Measured on the retained Garnet A_5 case `a5-complex-kernel-garnet` and its run (80 circuits, set `a8782702`). The stack that ran them
is iqm-client 34.0.3 (interpreter `gq-max`, exploratory), not the 36.0.0 stack above (see the open question in the pitfalls reference).

### Native transpile: `scripts/iqm_native_compile.py`

```sh
iqm-python scripts/iqm_native_compile.py CASE_DIR [--out FILE] [--optimization-level N]
```

Reads each case circuit back into Qiskit with `deserialize_instructions`, runs `transpile_to_IQM` at optimization level 1 against the
retained `calibration/dynamic-quantum-architecture.json` (no network, no account), and serializes the result. The case writes one measure
key `m` for all measured qubits and the bridge reads keys as `creg_len_index_clbit`, so the tool splits each measure into one per
qubit under `m_<n>_0_<i>`.

| 80 circuits | prx | cz | measure | move |
|---|---|---|---|---|
| case bytes | 4264 | 1296 | 264 | 0 |
| native transpile | 2356 | 1296 | 264 | 0 |

Rows are keyed by circuit name and a repeated name is refused (`row_keys`). The script first made each circuit one item of `parallel.ordered_map`,
and that layout was a measured regression: on a 32-worker machine the 80-circuit case takes 21.2 s wall and 518 CPU-s
pooled against 7.4 s and 16 CPU-s serial, since each circuit compiles in about 0.1 s and every worker pays the qiskit and iqm
imports and a backend build. Chunks of 40 circuits with one backend per chunk take 7.0 s, byte-identical, and the script now
compiles in such chunks (`MIN_CHUNK = 40`, `chunk_circuits`, `compile_chunk`). The one-circuit-per-item pooled run at 30c9a4bd3 reproduced the table above; the chunked form entered at 22b31bcaa.

The native single-qubit merge removes 44.7 percent of the prx instructions and changes no cz, measure or move count. Equivalence of
the merged circuits held on the A_5 case ("Review bounds" below: outcome probabilities within 2.78e-12, six unitaries equal up to
output phases); a new case repeats that check before any use.

### Offline readout inversion: `scripts/iqm_rem_offline.py`

```sh
"$PYTHON" scripts/iqm_rem_offline.py RUN_DIR --analysis-root CHECKOUT [--out FILE]
```

`CHECKOUT` is a checkout that retains the case (main holds it since PR 1039, so `--analysis-root .` serves from the repository root); the tool loads `gororoba_quantum/a5_complex_kernel_decision.py` and
`scripts/iqm_complex_kernel_analyze.py` from it by file path (`analysis_module`), never by a top-level import. The tool inverts the selector qubit's readout channel,
p0 = (q0 - e10) / (1 - e01 - e10), with the heralded error rates of the run's own calibration metrics (`metrics.ssro.measure.constant.QBn.error_0_to_1`
and `error_1_to_0` with the `:herald=measure.constant` suffix first) and reruns the preregistered tally. For QB8, e(0 to 1) is 0.0002 and e(1 to 0) is 0.0115.
N_c per operand raw against corrected: s016 15.9391, s124 4.8344, s412 12.1205, s808 8.1297, deltas under 2e-15. The estimator is a ratio of arm
differences and a readout channel is affine in the zero fraction, so inversion scales every difference by 1 / (1 - e01 - e10), which
cancels: N_c is invariant to this mitigation by construction. `propagate_rem` scales the observed arm differences and variances by
1 / (1 - e01 - e10) and its square, never a binomial variance recomputed on inverted counts, so N_c, its standard error and the
visibility test equal the raw values. Replayed on main against the case commit 768f44d62: deltas 0.0. iqm-error-reduction and mthree
were not installed in that environment, so the inversion is written out.

### Transport bytes: `scripts/iqm_transport_capture.py`

```sh
iqm-python scripts/iqm_transport_capture.py CASE_DIR [--job kernel] [--qc garnet] [--out FILE]
iqm-python scripts/iqm_transport_capture.py --self-test
```

Records the bytes `iqm_platform.Client.post` puts on the wire through a recording transport and builds the `RunRequest` that iqm-client would
send, serialized by `model_dump_json()`. For the 80-circuit body: the repository's canonical sorted-key form (`body_sha256`) hashes 5c408519...; its wire
bytes (`json.dumps`, insertion order) are 464,636 bytes with sha256 1114728f...; iqm-client's are 541,790 bytes with sha256 2d689019....
The circuits agree as data. iqm-client names eight more request fields at their defaults (`dd_mode`, `dd_strategy`,
`max_circuit_duration_over_t2`, `move_gate_validation` strict, `move_gate_frame_tracking`, `move_validation_mode`,
`move_gate_frame_tracking_mode`, `qubit_mapping`) and encodes compactly in model order, so moving submission to iqm-client keeps the
digest binding only if the receipt keeps hashing the canonical body and a second field records the hash of the bytes posted; the added
defaults are explicit but server-visible request fields the approval did not name.

### The receipt binding (`iqm_jobs.post_job`, `iqm_records.check_wire`)

`post_job` encodes the body with `iqm_platform.wire_bytes` (`json.dumps(body).encode()`), writes the posted bytes to `submitted-body.json`
before the checkpoint, writes `wire_sha256` into `submission-state.json` and `submission.json` beside `body_sha256`, and posts those exact
bytes through `Client.post_bytes`. `check_wire` requires `submitted-body.json` to hash to `wire_sha256` and to re-encode (sorted keys)
to `body_sha256`. `wire_sha256` names the repository submitter's bytes, not iqm-client's; a change of serializer shows as a digest change. The
transport hash was confirmed and PR 1054 merged it.

## MCP server (`scripts/iqm_mcp_server.py`, read tools plus one asking tool)

Runs over stdio on the system Python (mcp 2.3 MCPServer), imports nothing from the client stack, rereads `IQM_TOKENS_FILE` every call,
raises `ToolError` with the route and the service's message on failure, and submits nothing and books nothing. The registration
(server name `iqm`, launcher, environment) and per-client approval settings belong to each MCP client's own configuration.

| tool | reads |
|---|---|
| `iqm_quantum_computers` | every QC: alias, status, health, queue, station control version |
| `iqm_quantum_computer` | one QC: limits, pricing, description |
| `iqm_queue_availability` | pay-as-you-go windows |
| `iqm_timeslots` | timeslots |
| `iqm_architecture` | dynamic architecture of an explicit or default calibration identity |
| `iqm_metrics` | metrics of an explicit or default identity, optionally one locus |
| `iqm_artifact` | a configuration artifact |
| `iqm_credit` | account type, balance, expiry |
| `iqm_tokens` | token scopes and expiries |
| `iqm_job`, `iqm_job_artifact` | a job and its results |
| `iqm_cancel_job` | cancels a job (asks every time; the one mutating tool) |

Each dictionary GET response retains `_observation` with the exact request path and subsecond UTC start and end times; the interval
belongs to that GET and is no atomic snapshot. `iqm_architecture(alias, calibration_set_id=None)` resolves the default identity before reading;
pass the returned `calibration_set_id` to `iqm_metrics` or back to the architecture call, since default resolution can change between calls
and a mismatch raises. `scripts/iqm_platform.py check` holds the tool set and the mutating annotation (README "MCP"; gate `core-590`).

## Review bounds (PR 1054 Codex review, 2026-11-28)

- Readout inversion leaves N_c invariant only once the visibility gate resolves: with the retained QB8 rates and counts
  (597, 1000, 500, 1000) in both arms the preregistered estimator moves from `None` to 8.0, because it recomputes binomial
  variance on inverted counts. Propagate the observed arm variance by 1 / (1 - e01 - e10)^2 before any decision use.
- `iqm_native_compile.py` refuses duplicate circuit names (fixed in PR 1054); the A_5 case reports all 80 entries.
  Native-compile equivalence held on that case: largest outcome-probability difference 2.78e-12, six unitaries equal up to
  output phases within 1.34e-11. Split measure keys change the result format, so a compiled case reconstructs `m` for the tally.
- A 4xx refusal frees the job whatever its body (JSON, plain text or HTML) since PR 1054; a non-JSON 2xx and a 202 without an
  id stay unconfirmed, and a 429 retry resends the same bytes (`tests/scripts/test_iqm_wire_receipt.py`).
- The library inventory maps the `iqm` import root to iqm-client, iqm-data-definitions, iqm-pulla, iqm-pulse and
  iqm-station-control-client. `gq-max` holds iqm-pulla 16.0.0 beside the iqm-client 34.0.3 set, which `uv pip check` reports as four
  incompatibilities; `docs/notes/gq-max.lock.txt` leaves iqm-pulla out so a fresh resolve succeeds.
- Keep `iqm-submission-v1`: `wire_sha256` is additive and `check_wire` enforces it only when present.
