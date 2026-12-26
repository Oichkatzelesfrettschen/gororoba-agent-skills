# Workflow, records and billing

Every fact names its source in gororoba-quantum. Paths are repository-relative; `README` is `docs/notes/iqm/README.md` on main.
Values marked "snapshot" were read on the date given and change; read the live value (`iqm_quantum_computer`, `iqm_credit`,
`iqm_metrics`) on the submitting day.

## Account, credential and API

- IQM Resonance serves Emerald, Garnet and Sirius (superconducting transmons) and a mock twin of each behind IQM Server's REST
  API (v1, released 2025-09-01) and a GraphQL API. IQM moved from meetiqm.com to iqm.tech in May 2026; the retired
  `cocos.resonance.*` URLs are rejected by iqm-client 36, and `iqm.com` and `developers.iqm.com` belong to an unrelated company
  (README, intro).
- An API token is personal, scoped to one workspace, with scopes `job_execution` (submit and manage own jobs, list timeslots),
  `timeslot_management`, `account_management`, `account_analytics`; at most 10 active tokens per account. A token of scope
  `job_execution` only leaves timeslot booking unavailable (README "Account and credential", "Cost"). Read the plan, balance
  and expiry of an account live (`iqm_credit`, `iqm_platform.py`); no figure of one account belongs in a shared note.
- `IQM_TOKENS_FILE` names the pair file; scripts reread it every call. iqm-client 36's `TokensFileReader` decodes a JWT `exp` claim
  that an opaque Resonance token lacks, so pass the access token as `token=` (README "Account and credential", "Qiskit").
- `"$PYTHON" scripts/iqm_platform.py refresh` (a credential rotation: run it on the operator's word) renews the pair through `POST /api/v1/tokens/current/refresh` and `/activate`: it
  requests `activated: false`, writes the new pair aside and activates it before replacing the file, since activation
  invalidates the refresh token at once. Cloudflare answers the default `Python-urllib` User-Agent with error 1010, so every client
  names its own (`scripts/iqm_platform.py` docstring, `USER_AGENT`). The transport sleeps 10 s when `RateLimit-Remaining` drops under
  300 and retries a 429 after `Retry-After` plus 1 s, six times (`urllib_transport`).
- Subcommands of `scripts/iqm_platform.py`: `snapshot --out DIR` (read-only account snapshot, no ids or emails kept),
  `notifications` (dashboard update feed, browser cookie only), `check DIR [--agents FILE...]`, `facts DIR`, `refresh [--min-days N
  --days D]`, `--self-test`. Gate `core-590` checks the hardware table and the MCP tool set (README "Gates and snapshot state").

### Job body and statuses

A circuit job body carries `circuits` (each `{name, instructions:[{name, locus, args, implementation}]}`), `shots`, `qubit_mapping`,
`calibration_set_id`, `heralding_mode` (`none`, `zeros`), `active_reset_cycles`, `dd_mode` (`disabled`, `enabled`) with an optional
`dd_strategy`, `move_gate_validation` (`strict`, `allow_prx`, `none`), `move_gate_frame_tracking` (`full`,
`no_detuning_correction`, `none`) and `max_circuit_duration_over_t2` (README "API surface"). Status runs `waiting`, `processing`,
then `completed`, `failed` or `cancelled`; metrics hold compilation, execution, runtime and `billed_seconds`. Query parameters of
the submit route: `use_timeslot`, `iteration_id`, `tag`. `iqm_jobs.body_of` posts only `circuits`, `shots`, `heralding_mode`, `active_reset_cycles`
(when not null) and `calibration_set_id` (when pinned); every other field takes the server default.

The REST routes a case touches: `GET /api/v1/quantum-computers/{qc}` (status, health, limits, pricing), `/queue-availability`,
`POST /api/v1/jobs/{qc}/circuit`, `GET /api/v1/jobs/{id}` and `/artifacts/{measurement_counts, measurements, runtime_estimates,
sweep_results}`, `POST /api/v1/jobs/{id}/cancel`, `GET /api/v1/calibration-sets/{qc}/{id|default}` with `/dynamic-quantum-architecture`
and `/metrics` (README "API surface"). A deprecated version answers `IQM-API-Deprecated: true`.

## Devices (snapshot 2026-10-22, IQM station control 50.0.0, IQM Server 3.0.1)

| QC | qubits | couplings | PAYG credits per s | timeslot per hour | shots / circuits / instructions max | gates |
|---|---|---|---|---|---|---|
| garnet | 20 | 30 | 0.50 | 1800 | 20000 / 100 / 10000 | prx, cz (slepian_crf), measure, measure_012, measure_fidelity, cc_prx, prx_12, reset_wait |
| garnet:mock | 20 | 30 | 0.00 | none | 20000 / 500 / 10000 | cz is crf_crf, prx drag_crf |
| emerald | 54 | 90 | 0.75 | 2400 | 200000 / 1000 / 100000 (read 2026-12-25) | as Garnet; measure_fidelity shelved_constant |
| emerald:mock | 54 | 90 | 0.00 | none | 200000 / 1000 / 10000 | cz tgss |
| sirius | 16 (24 listed) | 24 | 0.30 | 1080 | 20000 / 100 / 75000 | adds move; cz crf_crf to resonator COMPR1 |
| sirius:mock | 24 | 24 | 0.67 | none | 20000 / 200 / 20000 | priced, unlike the other mocks |

Source: README "Hardware" table (generated from `docs/evidence/iqm/hardware.json` by `scripts/iqm_platform.py check`). The server
limit of 2,000,000 executions per job holds for Garnet and Sirius (README "Cost"; `MAX_EXECUTIONS` in `scripts/iqm_complex_kernel_case.py`,
PR 1039). Emerald's rose to 5,000,000 with its other limits (`docs/evidence/iqm-job-limits/README.md`, read 2026-12-25; the snapshot of
2026-10-22 held 20000 / 100 / 30000 and 2,000,000). The caps in the case scripts stay as they are. Queued jobs per user: 200 on the three QPUs
and emerald:mock, 100 on garnet:mock and sirius:mock.

Medians of the default calibration sets (snapshot): Garnet T1 39 us, T2 Ramsey 9 us, T2 echo 22 us, PRX RB fidelity 0.99930, readout
0.9804, CZ IRB 0.99407, prx 16 ns, cz 40 ns, measure 480 ns. Emerald 49, 15, 39 us, 0.99967, 0.9879, 0.99722, 24 ns, 40 ns, 360 ns.
Sirius 28, 10, 23 us, 0.99880, 0.9820, 0.97090, 40, 104, 400 ns (README "Hardware").

Garnet specifics (README "Hardware"): chip M194 variant P08, drive 4.488 to 4.770 GHz, readout 5.062 to 6.098 GHz, T1 16 to 67 us,
three probe lines; CZ `slepian_crf` on all 30 pairs; QB15 couplings are the weakest (QB19-QB15 0.886, QB14-QB15 0.942) and QB15
reads out worst (0.893); `measure` also offers `fast_constant`; `measure_012` is calibrated on QB1, QB3, QB7, QB9 and QB14
(README "Hardware", "Readout"; `docs/notes/iqm/os-4.7.md`). Garnet has no resonator, so MOVE count is 0 in a Garnet compile
(`docs/notes/iqm/native-sdk-comparison.md`, PR 1054). AWG channels sample at 2 GS/s with 8-sample instruction granularity on Garnet.
A gate's implementation can differ per locus (the DQA override map).

Availability: pay-as-you-go windows come from `iqm_queue_availability`; Garnet shows a daily calibration gap of about 1.5 h
(Emerald 2.25 h, Sirius 3.5 h), and each QPU closes for an OS release (IQM OS 4.7 closed Garnet 2026-10-21 01:30Z to 15:00Z)
(README "IQM OS 4.7 upgrade"). Booking a one-hour timeslot costs 1800 credits on Garnet.

Balance: read `iqm_credit` before pricing. A lot of credits ends at its stated time and the unspent remainder goes with it, so
a figure in a record is a dated snapshot and none is the balance. Each run's `results.json` holds its `credit_after`, and the
README section "Cost" of a case holds the read taken before it.

## Case and run records

A case directory (`results/iqm/cases/NAME/`) holds:

- `cases.json`, schema `iqm-circuit-case-v1`: `case`, `question`, `ideal`, `qcs`, optional `prediction_sha256`, and `jobs`. A job row has
  `job`, `circuits` (each `{file, sha256}`), `shots`, `options` (`heralding_mode`, `active_reset_cycles`, optional `calibration_set_id`
  as a string or a map per QC), `expected_seconds` and, for a charged job, `max_credits` as a map per QC (`garnet:mock`: 0)
  (`gororoba_quantum/iqm_records.py`, `scripts/iqm_jobs.py` `job_row`, `body_of`; `results/iqm/cases/a5-complex-kernel-garnet/cases.json`, PR 1039).
- `circuits/*.json`, one file per circuit, digest-bound by the row.
- `prediction.json` when the case binds one: `validate_job` refuses a missing file or a digest that differs from `prediction_sha256`.
- `calibration/` (the case's own copy of the dynamic architecture and metrics the plan used).

A run directory (`results/iqm/runs/STAMP-QC-CASE-JOB`, with `:` in the QC written `_`, and STAMP in `YYYY-MM-DDTHHMMSSZ`) adds:

- `submission-state.json` (exclusive, written before the POST: state, qc, job, `body_sha256`), `submission.json` (`iqm-submission-v1`:
  `job_id`, `qc`, `job`, `cases_sha256`, `body_sha256`, `approval`, `max_credits`, `price_per_second`, `expected_seconds`, `credit_before`,
  `submitted_at`), `submission-unconfirmed.json` when the POST answered without an id.
- `results.json` (`iqm-results-v1`: `job_id`, `status`, `metrics`, `compilation`, `errors`, `shots_per_circuit`, `credit_after`,
  `credits_charged`, `billed_credits`, `raw_sha256`, and `ceiling_cancel` after a cancel). `credits_charged` is the whole account's balance
  delta over the window, so a concurrent job or a lapse mixes into it (a delta can exceed the job's billed credits several times over); `billed_credits` and `iqm_jobs.run_facts` `charge` (billed seconds times `price_per_second`) belong to this job.
- `raw/job.json`, `raw/measurements.json`, `raw/measurement_counts.json` and, when served, `raw/runtime_estimates.json`, kept byte for byte
  and never rewritten by a later collection or analysis (`AGENTS.md` "Records").
- `ceiling-cancel.json` (reason, HTTP status, reply, time) for a cancelled job; `analysis.json` from the analyzer.

`iqm_records.validate_run` rejects, naming the run directory: a receipt that is not `iqm-submission-v1` or lacks an approval; a case
that is not `iqm-circuit-case-v1`; a job missing from the case; a circuit differing from its digest; `cases.json` differing from
the receipt; a `results.json` naming another job or a nonterminal status; any raw file differing from its recorded digest;
`raw/job.json` disagreeing with `results.json`; a completed run whose retained files differ from `job.json` plus the two artifacts
(`runtime_estimates.json` optional); shots differing from the case, where `shots_ok` admits more than zero and at most the requested
shots per circuit under `heralding_mode: zeros`. `load_run` reads without judging; the module reads files only.
Since PR 1054 (merged 2026-11-28) a receipt carrying `wire_sha256` retains the posted bytes as `submitted-body.json`, and `check_wire` requires
their digest to match and their sorted-key re-encoding to match `body_sha256`; older receipts predate it (`iqm_records.check_wire`).

## Submit and collect: every refusal

`submit` (`scripts/iqm_jobs.py`) refuses, in order: an empty approval; a `cases.json` digest that differs from `--approved-cases-sha256`;
a QC outside the case's `qcs`; a QC not `online` and `healthy`; a charged job (ceiling above 0) with no `max_credits` for the QC in the
approved case, or a `--max-credits` that differs from it; an expected ceiling above `--max-credits`; another submission holding
the runs directory lock (`flock`); a run directory for the same QC, case, job and digest that is not a settled unrun (only a
failed or cancelled job with an explicit `billed_seconds` of 0 frees the job); a copied `cases.json` whose digest differs. A 4xx answer deletes
the copy (no job exists) so the corrected case posts again; any other nonsuccess or an answer without an id writes
`submission-unconfirmed.json` and stops. `--dry` runs the refusals through the duplicate check and sends nothing.

`collect` takes an exclusive lock on the run directory (a second collection fails), returns an existing `results.json` after
rechecking every raw digest, polls to a terminal status (default poll 5 s, but 0.25 s for a priced job; default timeout 3600 s), keeps
`job.json` and, for a completed job, `measurements` and `measurement_counts` (any other HTTP status than 200 raises; `runtime_estimates`
tolerates 404), checks that the keys of one circuit hold equal shot counts, reads the credit again and writes `results.json`.

## Pricing

- **Rule.** A pay-as-you-go job costs `billed_seconds` times the QC's price per second; `billed_seconds` is `runtime_seconds` rounded up
  to whole seconds, per job; `runtime_seconds` is compilation plus execution, and on all sixteen jobs of the v3 refit runtime exceeds execution by
  exactly the compilation seconds. The wait between compilation and execution, post-processing and the notification after
  `execution_ended` are not billed (README "Cost", "What the Garnet runs measured"; `iqm_jobs.ceiling_breach` comment).
- **Ceiling arithmetic.** `ceiling_credits(expected, price, fixed=1.6) = ceil(fixed + expected) * price`, and `fixed` is 0 for the
  reset-billing pilot whose expected seconds already include it. `ceiling_seconds = floor(max_credits / price)` and the cancel
  threshold is `ceiling_seconds - 1.0` (`cancel_threshold_seconds`). Example: 10.5 credits on Garnet buys 21 s and cancels at 20 s;
  4.5 credits on Emerald buys 6 s (the retained cancelled job's reason read "within 1.0 s of the 6 billed seconds").
- **Estimate model.** Garnet bills ceil(runtime), not ceil(estimate): the estimate is a fixed 1.60 s plus each shot's schedule and
  ran from 0.63 s below to 1.50 s above the runtime of the retained jobs, so the ceiling adds 1.60 s to the shot schedule
  (README "What the Garnet runs measured", "Billing"; timing pilot `docs/design/iqm-garnet-timing-pilot.md`). The mock's estimate is a
  fixed 1.60 s plus 0.407 ms per shot in passive reset and about 9 us per shot under one active-reset cycle; extra circuits at equal
  total shots cost nothing in the mock (timing pilot, "Mock results").
- **Execution fit (twelve jobs, v2).** execution = (compile estimate - 1.6 s) + 0.162 s + 7.862 us per circuit-shot + 6.338 us per
  executed mid-circuit measure record, largest residual 0.168 s; runtime exceeds execution by 0.04 to 0.411 s. Records = shots times
  the mid-circuit measures of the circuits. The per-record term rests on the main pinching run (564,000 records, executed 8.793 s
  against 5.241 s predicted by the older fit) (README "Cost"; `scripts/iqm_measurement_sequence.py` `BILLING_MODELS`, `check_billing_fit`).
- **Refits.** v3 over sixteen jobs: 0.135 s + 7.620 us per circuit-shot + 6.462 us per record, largest residual 0.227 s; the four
  later jobs sit 0.173 s faster and v2 over-predicted each by 0.039 to 0.289 s (`docs/evidence/iqm-garnet-billing-v3/README.md`).
  v4 adds per-shot circuit-duration terms: on Garnet the sum term lowers the largest leave-one-out residual without the anchor job from
  0.252 s to 0.199 s (0.1986 s in the evidence note); none predicts the Emerald third-length job (residual 5.0 to 5.8 s); a case that
  sizes a job adopts a model in the change that first uses it (`docs/evidence/iqm-billing-v4/README.md`).
- **Margin recipe.** Corrected worst case = execution + 0.17 s fit residual + 0.42 s runtime-over-execution; set the threshold at
  least 1 s above it. Worked: the pinching circuits' worst case 9.41 s needs a threshold of 10.41 s, so 6.0 credits (threshold 11.0 s);
  5.71 credits would buy 11 s and a 10.0 s threshold with 0.59 s margin; the case that carried 5.0 credits ran 9.035 s against a 9.0 s
  threshold (README "Cost"). The A_5 builder sizes shots so a 2.2 times runtime overrun still clears the threshold by at least
  1.5 s, the latency of the stop after a cancel (`OVERRUNS`, `OVERRUN_MARGIN_MIN_SECONDS`, PR 1039).
- **Case price check.** A case sized from billing v4 reports v3, v4_max and v4_sum seconds and the band under the all-jobs schedule error
  (`scripts/iqm_grover_plane_sizing.py`, gate `core-iqm-grover-plane-sizing`).

### Retained QPU jobs (computed from `results/iqm/runs/*/results.json` and `submission.json`)

Columns: run date and case-job, status, billed s, runtime s, execution s, compilation s, compile estimate s, billed credits (billed s
times price), receipt `max_credits`, receipt `expected_seconds`. The ceiling and expected columns are the receipt's; the older `cases.json` files (timing, reset-billing, signed-probe) predate `max_credits`.

| run | status | billed | runtime | execution | compilation | estimate | credits | ceiling | expected |
|---|---|---|---|---|---|---|---|---|---|
| 2026-10-22 garnet reset-billing-pilot-p-2x2000-passive | completed | 2 | 1.306 | 1.265 | 0.041 | 2.804 | 1.00 | 1.5 | 2.8 |
| 2026-10-22 garnet reset-billing-pilot-a-2x2000-active1 | completed | 1 | 0.205 | 0.150 | 0.055 | 1.617 | 0.50 | 1.5 | 1.635 |
| 2026-10-23 garnet signed-kernel-probe-strong | completed | 2 | 1.590 | 1.479 | 0.112 | 2.457 | 1.00 | 2 | 1.5 |
| 2026-10-23 garnet signed-kernel-probe-weak | completed | 7 | 6.520 | 6.110 | 0.411 | 5.886 | 3.50 | 5 | 7.5 |
| 2026-10-23 garnet kernel-cancellation-probe-cancellation | completed | 3 | 2.228 | 1.860 | 0.368 | 2.431 | 1.50 | 2.5 | 3.348 |
| 2026-10-23 garnet signed-kernel-null-retest-probe-0 | completed | 10 | 9.849 | 9.524 | 0.325 | 8.458 | 5.00 | 6 | 9.92 |
| 2026-10-23 garnet signed-kernel-null-retest-calibrate | completed | 1 | 0.713 | 0.642 | 0.071 | 1.838 | 0.50 | 1.5 | 1.24 |
| 2026-10-25 garnet idle-schedule-train-readout-probe | completed | 2 | 1.918 | 1.765 | 0.153 | 2.521 | 1.00 | 4 | 4.266 |
| 2026-10-25 garnet measurement-window-qpu-probe-unitary-n16-s0p | completed | 1 | 0.221 | 0.162 | 0.059 | 1.601 | 0.50 | 1 | 0.01 |
| 2026-10-25 garnet measurement-window-qpu-probe-measure-n16-s0p | completed | 1 | 0.277 | 0.203 | 0.074 | 1.602 | 0.50 | 1 | 0.01 |
| 2026-10-25 garnet measurement-sequence-diagnostic-diagnostic | completed | 1 | 0.349 | 0.249 | 0.100 | 1.652 | 0.50 | 1 | 0.256 |
| 2026-10-26 garnet measurement-sequence-pinching-probe-probe | completed | 1 | 0.514 | 0.407 | 0.107 | 1.645 | 0.50 | 1 | 0.218 |
| 2026-10-26 garnet measurement-sequence-pinching-pinching | completed | 10 | 9.035 | 8.793 | 0.242 | 5.314 | 5.00 | 5 | 5.241 |
| 2026-10-26 garnet qet-compensated-ladder-ladder | completed | 13 | 12.432 | 12.276 | 0.156 | 13.418 | 6.50 | 8 | 12.191 |
| 2026-11-20 emerald idle-schedule-train-readout-emerald-probe | cancelled | - | - | - | - | 2.541 | 0 | 4.5 | 2.088 |
| 2026-11-20 garnet grover-line-ccz-grover | completed | 2 | 1.273 | 1.175 | 0.098 | 2.136 | 1.00 | 2.5 | 3 |
| 2026-11-21 emerald idle-schedule-t1-emerald-probe | completed | 3 | 2.641 | 2.408 | 0.233 | 3.142 | 2.25 | 12 | 3.168 |
| 2026-11-21 garnet packed-pauli-response-garnet-packed | completed | 2 | 1.832 | 1.636 | 0.196 | 2.231 | 1.00 | 5 | 5.111 |
| 2026-11-21 garnet grover-depth-sedenion-walsh-grover | completed | 3 | 2.435 | 1.999 | 0.437 | 2.594 | 1.50 | 3.5 | 5.4 |
| 2026-11-21 garnet grover-depth-sedenion-walsh-sedenion | completed | 1 | 0.630 | 0.514 | 0.116 | 1.771 | 0.50 | 1.5 | 1.05 |
| 2026-11-22 emerald idle-schedule-third-length-emerald-probe | completed | 10 | 9.832 | 9.505 | 0.327 | 4.541 | 7.50 | 9 | 4.734 |
| 2026-11-23 garnet grover-plane-mirrored-101-grover | completed | 9 | 8.257 | 7.921 | 0.336 | 6.019 | 4.50 | 9.5 | 9.299 |
| 2026-11-28 garnet a5-complex-kernel-garnet-kernel (PR 1039) | completed | 8 | 7.167 | 6.404 | 0.763 | 5.019 | 4.00 | 10.5 | 7.109 |

Observations: the mock estimates run above the QPU's (the 2026-10-22 mock timing jobs read 2.0 to 3.2 s for 0.3 to 1.2 s of
shots); the Emerald third-length QPU job executed 9.505 s where its mock estimated 1.53 s of execution; the Emerald t1 job projected at
least 7 billed seconds from the cancelled predecessor and billed 3 (the predecessor's slow execution did not repeat).

## The written case

A case under `results/iqm/proposals/NAME/CASE.md` is the object the approver approves. The A_5 case (`results/iqm/proposals/a5-complex-kernel-garnet/CASE.md`,
PR 1039) holds, in order: Question; Why a simulation cannot answer it; Mechanism; Synthesis; the mutation control; the patch of
qubits; Operands, circuits and order; Estimators and the preregistered rule; Predictions and power; Coherent-error audit through the
noise model; Cost (billing v4 sizing, ceiling, cancel threshold, overrun margins); Steps before a submission (`build --live`, approval
of the digest for the mock, mock run and collect, approval of the identical digest for Garnet, `submit`, `collect`, the analyzer);
Falsifiers; Retention plan; Residual risk. It states the pull request carries the digest. A machine-readable `case_meta.json` beside it
(`scripts/check_case_contract.py --check CASE_DIR [--require-approval]`, schema `case-contract-v1`, provider `iqm` block with `qc`,
`max_credits`, `price_per_second`, `calibration_set_id`, `prediction_sha256`) and `scripts/preflight_check.py --provider iqm RUN_OR_CASE_DIR`
(six gates; IQM: prediction digest, balance in the receipt, seed provenance, expected seconds priced inside `max_credits` and
the balance, pinned set equals the compiled one, quoted approval and job id in the receipt) are described in
`docs/notes/machine-routing.md` ("Case contract", "Pre-flight gates").

## Measured Garnet facts a case starts from (README "What the Garnet runs measured")

- **Reset.** One active-reset cycle shortens a shot from 316 us to 37.5 us; QB1 sits 6.8 percent excited against 0.65 percent passive;
  all-zeros heralding removes the excitation and kept 55.9 percent of shots on the seven-qubit probe with no top-up; a heralded
  job's runtime exceeded its estimate by 0.63 s. The A_5 job (80 circuits, 5,800 shots, set `a8782702`) returned 4,946 to 5,589 shots
  per circuit and the builder plans a kept fraction of 0.5 (`PLANNING_RETENTION`).
- **Schedule.** A circuit job runs gates as soon as possible (ASAP): 68 arms on 34 qubits resolved ASAP at 13 to 59 standard errors
  (claim `iqm-garnet-idle-schedule`; `docs/design/iqm-garnet-idle-schedule-train-readout.md`). The decay ran faster than a model with
  16 ns per prx and calibrated T1 (apparent T1 a median 0.53 of calibrated), and that 16 ns conflicts with the mock estimator's 40 ns per
  layer and a 32.5 ns per layer back-solve, so a prediction that depends on idle length states the gap as uncertainty.
  On set `be070414` the QPU compiles a mid-circuit measure to 1.096 us and a circuit to a 4.344 us base, the mock to 1.772 us and 8.684 us.
  On Emerald the idle gap per pulse beyond the nominal 24 ns read 21.4 ns (2026-11-21) and 22.9 ns (2026-11-22) with b of 5.84 us and
  3.37 us per train, so the line moves between days (`docs/notes/iqm/emerald-idle-schedule-t1-result.md`,
  `emerald-idle-schedule-third-length-result.md`).
- **Over-rotation.** Fitted with its own readout pair, QB11's prx over-rotates by -0.30 +- 0.06 percent and QB6's by -0.18 +- 0.07
  percent (a later run: QB11 +0.15 +- 0.07 percent); driving all 20 qubits at once, 13 fit the linear train model and 7 do not.
- **Coherent error.** The 199-CZ signed probe read even offsets of -0.022 and -0.012 against +0.029 from the calibration model, and kept
  a visibility of 0.058 after null subtraction (the 37-CZ probe kept 0.36 against 0.48 modeled). The even part's response to each
  stationary coherent error is 5 to 10 percent of the noiseless one.
- **Null offset.** On the 199-CZ compile the odd part at t = 0 reads +0.0136 in the model and +0.0025 +- 0.0031 on Garnet.
- **Readout.** `measure_012` is absent from the Qiskit Target, so a leakage readout goes through circuit JSON. `garnet:mock` accepts it and
  returns no outcome (the job failed validation with "Circuit 45: Circuit contains no measurements"). The QPU
  path is untested.
- **Grover depth.** The line-native Grover of mark 101 kept marked-state retention 0.831, 0.730, 0.519 at depths 1 to 3 (bend
  f = -0.122 against 0 geometric); `scripts/iqm_grover_fourth_depth.py` and `iqm_grover_plane_case.py` carry the follow-up cases.
- **A_5 complex kernel (PR 1039, ledger row A5-669).** Null-subtracted coset-block readings N_c 15.81 +- 0.13 at s016 (exact 16), 11.99 +- 0.13 at
  s412 (exact 12), 4.70 +- 0.13 at s124 (exact 4), each inside the preregistered tolerance 2.0; the plain mutation at s412 read -0.692 (z 66.6
  below zero); one job (80 circuits x 5,800 shots, 8 billed seconds, 4.0 credits) on set `a8782702`, star QB13, QB3, QB8, QB9. A
  rerun on another set whose subtracted N_c leaves the 2.0 tolerance refutes it
  (`docs/evidence/a5-exceptional-fibers/ledger.tsv` row A5-669).

## Script modes (the Usage line of each docstring)

```
"$PYTHON" scripts/iqm_jobs.py (build DIR | check DIR | --self-test)
"$PYTHON" scripts/iqm_jobs.py submit CASE_DIR JOB --qc QC --approval QUOTE --approved-cases-sha256 HEX --max-credits C [--dry]
"$PYTHON" scripts/iqm_jobs.py collect RUN_DIR [--poll S] [--timeout S]
"$PYTHON" scripts/iqm_jobs.py analyze RUN_DIR... --out FILE [--replay]
"$PYTHON" scripts/iqm_platform.py (snapshot --out DIR | notifications --cookie-jar JAR --out DIR | check DIR [--agents FILE...] | facts DIR | refresh [--min-days N] [--days D] | --self-test)
"$PYTHON" scripts/iqm_sim.py run CASE_DIR [--qc garnet] [--seed N]
  "$PYTHON" scripts/iqm_sim.py --self-test
"$PYTHON" scripts/iqm_signed_probe.py (build DIR | check DIR | analyze RUN_DIR... --out FILE [--replay]
  | --self-test)
"$PYTHON" scripts/iqm_signed_resolve.py (build DIR [--live] | check DIR | analyze RUN_DIR... --out FILE
  [--replay] | --self-test)
"$PYTHON" scripts/iqm_cancellation_probe.py (build DIR [--live] | check DIR | analyze RUN_DIR...
  --out FILE [--replay] | --self-test)
"$PYTHON" scripts/iqm_probe_audit.py (--out FILE | --check FILE | --self-test)
"$PYTHON" scripts/iqm_idle_schedule_probe.py (build DIR [--live | --calibration-from DIR] [--qc QC] |
  check DIR [--qc QC] | study CASE_DIR --out FILE | power CASE_DIR --out FILE |
  analyze RUN_DIR --out FILE [--replay] | --self-test)
"$PYTHON" scripts/iqm_measurement_sequence.py (build DIR [--calibration-dir DIR] | check DIR
  | analyze RUN_DIR --out FILE [--replay] [--mock] [--gate-model preregistered|sign-pooled]
  | sweep [--reduced] [--gate-model M] | detect [--gate-model M] | project | --self-test)
"$PYTHON" scripts/iqm_measurement_preflight.py (build DIR [--shots N] [--main CASE_DIR]
  | check DIR [--main CASE_DIR] | analyze RUN_DIR --out FILE [--replay] [--mock] | --self-test)
"$PYTHON" scripts/iqm_measurement_diagnostic.py (build DIR [--calibration-dir DIR | --live] | check DIR
  | analyze RUN_DIR --out FILE [--replay] [--mock] | --self-test)
"$PYTHON" scripts/iqm_measurement_sequence_aer_check.py (run CASE_DIR --calibration-dir DIR [--tolerance X]
  | --self-test)
"$PYTHON" scripts/iqm_qet_ladder.py (build DIR [--calibration-dir D] [--pairs N] [--herald auto|zeros|none]
  [--shots N] [--shot-seconds S] [--idle-cc-angle zero|two-pi] [--reset active|passive] [--max-credits C]
  | check DIR | plan --calibration-dir D
  | predict DIR --calibration-dir D | analyze RUN_DIR --out FILE [--replay] | --self-test)
"$PYTHON" scripts/iqm_grover_line.py (build DIR --calibration SRC | check DIR | analyze RUN --out FILE [--replay]
  | --self-test)
"$PYTHON" scripts/iqm_garnet_followup.py (build DIR --calibration SRC | check DIR | --self-test
  | analyze RUN_DIR [RUN_DIR] --out OUT.json)
"$PYTHON" scripts/iqm_grover_fourth_depth.py (build DIR (--calibration SRC | --live) | check DIR |
  analyze RUN_DIR --out OUT.json | --self-test)
"$PYTHON" scripts/iqm_grover_plane_case.py (build DIR (--calibration SRC | --live) | check DIR |
  analyze RUN_DIR [--case-dir DIR] --out OUT.json | search)
"$PYTHON" scripts/iqm_grover_plane_sizing.py --out docs/evidence/iqm-garnet-grover-plane/variant_sizing.json
  "$PYTHON" scripts/iqm_grover_plane_sizing.py --check docs/evidence/iqm-garnet-grover-plane/variant_sizing.json
"$PYTHON" scripts/iqm_grover_plane_retained.py --out docs/evidence/iqm-garnet-grover-plane/fits.json
"$PYTHON" scripts/iqm_grover_plane_complement.py --out docs/evidence/iqm-garnet-grover-plane/complement.json
  "$PYTHON" scripts/iqm_grover_plane_complement.py --check docs/evidence/iqm-garnet-grover-plane/complement.json
"$PYTHON" scripts/iqm_packed_pauli_case.py (build DIR --calibration SRC | check DIR | analyze RUN_DIR --out FILE
  [--replay] | --self-test)
```

`build DIR [--live]` reads the current default calibration set (a free read, `IQM_TOKENS_FILE`) into `DIR/calibration` and rebuilds
circuits, prediction and digest (`iqm_cancellation_probe.py`, `iqm_grover_fourth_depth.py` docstrings); `check` rebuilds offline from that
copy and compares bytes. `analyze --replay` compares the output byte for byte with the recomputation. `--self-test` runs the script's
paired controls. `capture_iqm_docs.py` (--docs, --pypi, --changelog, --check, with `MANIFEST.json`) refreshes the captured OS 4.7 documentation;
`readout_information_iqm.py` constructs unassigned readout-context alternatives and chooses, compiles and submits nothing. The A_5 complex-kernel case (PR 1039) adds:
`"$PYTHON" scripts/iqm_complex_kernel_case.py (build DIR [--calibration SRC | --live] | check DIR)` and
`"$PYTHON" scripts/iqm_complex_kernel_analyze.py RUN_DIR [--case-dir DIR] [--out FILE]`, which refuses a run not on Garnet, a changed
`cases.json` or `prediction.json`, another calibration set, a shot that is not a bit and any mock outcome, and tallies the kept shots of each
(operand, kind, orientation) at the selector bit. The three tools of the native reference run on that run (main since PR 1054).

## Circuit and measurement formats

Instruction JSON is `{"name", "locus":[QBn...], "args":{...}}`. Retained argument names: `prx` `angle` and `phase` (radians); `cz` none; `barrier` none;
`measure` `key` and, for feedback, `feedback_key`; `cc_prx` `angle`, `phase`, `feedback_key` and `feedback_qubit`; `delay` `duration` in seconds, on a locus of
several qubits (`results/iqm/cases/qet-compensated-ladder/circuits/fb_m03_x.json`, `results/iqm/cases/measurement-sequence-pinching/circuits/delay-n1-s0p.json`).
`raw/measurements.json` holds a list with one object per circuit, each mapping a measure key to a list of shots, each shot a list of bits in locus order
(`raw/measurements.json` of the 2026-10-26 ladder run; `scripts/iqm_complex_kernel_analyze.py` tallies the selector bit of `m`).

## Retained cases and their tools (main)

`timing-pilot` and `reset-billing-pilot` (`iqm_jobs.py build`, gate `core-639`), `signed-kernel-probe` (`iqm_signed_probe.py`),
`signed-kernel-null-retest` (`iqm_signed_resolve.py`), `kernel-cancellation-probe` (`iqm_cancellation_probe.py`; mutation audit
`iqm_probe_audit.py`), `idle-schedule-train-readout` and its Emerald variants (`iqm_idle_schedule_probe.py`), `measurement-sequence-pinching`,
`-diagnostic`, `measurement-timing-probe`, `measurement-window-qpu-probe`, `measure-012-probe` (`iqm_measurement_sequence.py`,
`iqm_measurement_preflight.py` with its stop rule, `iqm_measurement_diagnostic.py`, `iqm_measurement_sequence_aer_check.py`),
`qet-compensated-ladder` (`iqm_qet_ladder.py`), `grover-line-ccz` (`iqm_grover_line.py`), `grover-depth-sedenion-walsh`
(`iqm_garnet_followup.py`), `grover-fourth-depth-mirrored`, `grover-plane-mirrored` and `-101` (`iqm_grover_plane_*.py`),
`packed-pauli-response-garnet` (`iqm_packed_pauli_case.py`). `scripts/iqm_sim.py run CASE_DIR [--qc garnet] [--seed N]` predicts a case
from the retained calibration (depolarizing PRX and CZ, unheralded readout; idle decoherence is not modeled there). Offline, the
CI gates read retained JSON with the standard library; the client stack is never imported (README "Gates and snapshot state").
