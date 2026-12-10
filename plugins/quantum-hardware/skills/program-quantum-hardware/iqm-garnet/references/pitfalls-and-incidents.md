# Pitfalls and incidents

Each rule names the record that taught it; paths are gororoba-quantum paths. `README` is `docs/notes/iqm/README.md`.

| Pitfall | Record | Rule |
|---|---|---|
| Wrong IQM host or documentation | README intro | IQM moved from meetiqm.com to iqm.tech in May 2026 and the old hosts redirect; `cocos.resonance.*` URLs are rejected by iqm-client 36; `iqm.com` and `developers.iqm.com` are an unrelated company. Use the captured `docs/notes/iqm/docs/` (OS 4.7 pages) and the live iqm.tech pages; the unversioned docs path served OS 4.6 on 2026-10-19 |
| Default HTTP User-Agent | `scripts/iqm_platform.py` docstring | Cloudflare answers the default `Python-urllib` agent with error 1010; every client names its own |
| Opaque token rejected by the client | README "Account and credential" | iqm-client 36's `TokensFileReader` decodes a JWT `exp` the token lacks, so pass `token=` read from the file; the client refuses `token=` together with `IQM_TOKENS_FILE` (os-4.7.md) |
| Token refresh with activation first | `iqm_platform.py refresh` | activation invalidates the refresh token at once; request `activated: false`, write the pending file, then activate; a rerun resumes from the pending file |
| QC name in the client URL | README "Qiskit" | the base URL names no QC and no `:timeslot` suffix; `garnet:timeslot` in a URL gets the name message |
| Credit delta read as the job's charge | a retained `results.json` whose delta exceeded its billed credits several times over | `credits_charged` is the account balance delta over the window; use `billed_credits` or `run_facts` `charge` |
| Pricing from the estimate | README "Billing" | Garnet bills ceil(runtime), the estimate carries a fixed 1.60 s, and the runtime exceeded the estimate by 3.72 s (pinching), 2.24 s (grover-plane-mirrored-101) and 2.15 s (A_5 job) and by 5.29 s on the Emerald third-length job; the README range of -1.50 to +1.39 s predates them. The cancel guard's estimate branch covers an estimate far above the budget; a runtime above the estimate is caught only by the runtime branch, so keep margin |
| Cancel margin under 1 s | README "Cost" | the pinching run billed 10 s and ran 9.035 s against a 9.0 s threshold of its 5.0 credits; set `max_credits` at least 1 s of threshold above the corrected worst case |
| Emerald priced from Garnet fits | `docs/notes/iqm/emerald-idle-schedule-third-length-result.md`, `docs/evidence/iqm-billing-v4/README.md` | the third-length job executed 9.505 s where 3.9 to 4.4 billed seconds were expected and its mock estimated 1.53 s; no duration term fitted on Garnet predicts it; price Emerald with margin and a retained cancel guard |
| Cancelled Emerald job | `results/iqm/runs/2026-11-20T082726Z-emerald-idle-schedule-train-readout-emerald-probe/ceiling-cancel.json` | the job waited 4.7 min between compilation and execution, then the guard cancelled at a 5.30 s runtime inside the 1.0 s margin of 6 billed seconds; it billed 0 and the credit read was unchanged after. The wait is unbilled |
| Rerun after a refused or half-sent submit | `iqm_jobs.refuse_earlier`, `post_job` | an existing run directory may stand for a live job; only a failed or cancelled job with an explicit `billed_seconds` of 0 frees it; a 4xx deletes the copy |
| Case rebuilt after approval | A_5 `CASE.md` (PR 1039) | a retired calibration set fails at station control; `build --live` changes the digest; an approval names the digest after that rebuild |
| Retained pilots resubmitted | README "Submission" | the timing, reset-billing and signed-probe cases predate `max_credits`; a charged resubmission refuses and a rerun goes through a new case |
| Mock treated as physics | README "Hardware", `iqm_sim.py` docstring | mock bits are random; mock timing differs from the QPU; `sirius:mock` is priced at 0.67 per second; `garnet:mock` returned no outcome for `measure_012` |
| Mock estimate above the model | A_5 `CASE.md` "Cost" | the 6,500-shot mock estimate read 8.50 s against 7.95 s modeled, so shots fell to 6,000 then 5,800; size from the mock's compile estimate beside the model |
| Signed overlap that survives every mutation | `docs/notes/algebra_circuit_rules.md#hardware-probes`, `scripts/iqm_probe_audit.py` | the overlap of the perturbation's output with the input equals t over (2 plus the absolute value of t) for every unit vector, because two left-multiplication products are antisymmetric on the sedenions, so the 2026-10-23 signed probe measured the device; run the mutation test before hardware |
| Odd part without a null arm | `scripts/iqm_signed_resolve.py` docstring | the original run read odd parts +0.0220 and +0.0058 with +t circuits before -t and no t = 0 arm; decide on D(t) = odd(t) - odd(0), arms +, -, -, + |
| Prediction that ignores coherent error | README "Coherent error dominates first-order observables" | the calibration noise model drops the signed first-order effect; the 199-CZ probe read -0.022 and -0.012 against +0.029; measure the case's coherent errors in the same job |
| Idle-length prediction | README "Schedule" | ASAP scheduling, apparent T1 a median 0.53 of calibrated, and 16, 32.5 and 40 ns per layer estimates that conflict; carry the gap as uncertainty |
| Block-ordered arms | README "Batch order" | a job runs under one calibration, so interleave +, -, -, + (and mirror about the job's center) to keep drift out of the odd part |
| Heralded shot counts | `iqm_records.shots_ok` | all-zeros heralding returns at most the requested shots; plan the kept fraction (A_5: 4,946 to 5,589 of 5,800), analyze kept counts |
| Qiskit measure keys | `docs/notes/iqm/native-sdk-comparison.md` (PR 1054) | the case writes one key `m` for all measured qubits; the Qiskit bridge reads `creg_len_index_clbit` per qubit |
| `measure_012` through Qiskit | README "Readout", os-4.7.md | absent from the Target and calibrated only on QB1, QB3, QB7, QB9, QB14 on Garnet; send circuit JSON directly |
| Final RZ gates | README "IQM OS 4.7 upgrade" | 4.7 keeps final RZs by default (Qiskit's Sampler appends basis changes after transpiling); Z-basis counts are unchanged, instruction counts are not; pass `remove_final_rzs=True` for the old behavior |
| Sirius MOVE and optimization level | README "Qiskit" | a high optimization level can place single-qubit gates on the resonator, which the star QPU rejects |
| Fake Garnet import | README "Qiskit" | `IQMFakeGarnet` is missing from the package `__init__` |
| One interpreter for IQM and IBM | README "Installation" | iqm-client caps qiskit, pydantic and packaging below the repository stack; keep `iqm-python` separate |
| Receipt hash against the wire | `docs/notes/iqm/native-sdk-comparison.md` (PR 1054) | before `wire_sha256`, `body_sha256` named the sorted-key body, not the posted bytes, so hashing the wire reproduced no receipt; retained pre-1054 receipts keep that meaning |
| Faulty qubits | README, `scripts/iqm_measurement_sequence.py` docstring, Emerald results | pinching skips QB11 (T1 collapsed in situ) and any qubit with prx error above a factor of the median; QB15 is Garnet's weakest and worst-reading qubit; Emerald QB44 failed its delay-fit gate (chi-square 33.9 on 2 degrees of freedom) |
| Idle-schedule Emerald line | Emerald result notes | a = 21.4 then 22.9 ns per pulse and b = 5.84 then 3.37 us per train on consecutive days; use within-job anchors |

## Open items and source conflicts

- **Interpreter for submission.** The scripts' own docstrings run `iqm_jobs.py`, `iqm_platform.py` and the MCP server under the repository
  `$PYTHON` with the standard library only (`scripts/iqm_jobs.py` Usage; `python-stack.md` intro: the repository's `$PYTHON` never imports the
  stack), and anything that compiles or transpiles for IQM runs under `iqm-python`. The case builders of PR 1039 import qiskit and
  qiskit-aer, so they run under the repository stack, not `iqm-python`. `docs/PYTHON.md` (Defaults, since PR 1050) names the
  pinned environment for case bytes: approved IQM case bytes build in the pinned `iqm-pin` venv on the
  repository pins and nowhere else.
- **Native-tool stack.** `native-sdk-comparison.md` reports an iqm-client 34.0.3 stack (`gq-max`, exploratory); the README pins 36.0.0, which
  includes iqm-error-reduction-tools 0.3.0 and mthree 3.0.0 that the note reports as not installed. Re-run the three tools under
  36.0.0 before quoting their counts as the 4.7 stack.
- **Runtime against estimate.** README "Billing" gives runtime minus estimate of -1.50 to +1.39 s on the retained Garnet jobs; the retained
  results show +3.72, +2.24 and +2.15 s (table in the workflow reference).
- **Idle per-layer times.** README "Schedule" holds 16 ns per prx (apparent-T1 ratio 0.53), 40 ns per layer (mock) and 32.5 ns per layer
  (back-solve of the retained QPU job); the claim `iqm-garnet-idle-schedule` is unchanged and the ratio is unreliable.
- **Not recorded in the notes.** The limit on queued jobs per user (read `GET .../limits`); a Sirius billing record; any dd_mode, REM or twirling
  job on Resonance; the QPU behavior of `measure_012` (untested).
- **Source lines of the conflicts.** Interpreter: `scripts/iqm_jobs.py`:37 (Usage under `$PYTHON`) and `docs/notes/iqm/python-stack.md`:12-14 and :56 against
  the README (`docs/notes/iqm/README.md`:310-313, the package installs the stack environment). Native stack: `docs/notes/iqm/native-sdk-comparison.md`:3
  (34.0.3, `gq-max`) against README:42 and :321 (36.0.0, iqm-error-reduction-tools 0.3.0, mthree 3.0.0). Runtime minus estimate: README:452 against the
  retained `results.json` files. Idle per-layer times: README:473-477.
