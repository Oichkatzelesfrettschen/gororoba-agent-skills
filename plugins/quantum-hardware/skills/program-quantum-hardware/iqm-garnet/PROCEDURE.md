Scope (formerly the `program-iqm-garnet` skill): Design, price, case, approve, submit, collect and analyze IQM Resonance jobs on Garnet (20 qubits, and its free twin garnet:mock), Emerald and Sirius through scripts/iqm_jobs.py, the iqm_records reader, the read-only iqm MCP tools and the native iqm-client comparison tools - the cases.json digest, the max_credits ceiling and cancel margin, whole-second billing, pinned calibration sets, active reset, heralding and mid-circuit measurement. Use for any IQM job, calibration, credit or queue read, or a gate-model circuit on a second vendor's chip.

# Program IQM Garnet

Garnet is billed by the whole second at 0.50 credits per second from a prepaid balance that expires, IQM Server accepts no
runtime or credit cap with a job, and each calibration set lives about a day. So price the job from retained billing, pin the
calibration set the case was planned against, let the free mock twin prove the request first, and let the approved ceiling
guard the paid job from the collect step. Facts (hardware table, billing fits, retained runs, API surface) live in
gororoba-quantum `docs/notes/iqm/README.md` (sections "Hardware", "Cost", "Submission", "What the Garnet runs measured"); each
fact in this skill names its source file. Repository rules in gororoba-quantum `AGENTS.md` ("Hardware services", "Seeds",
"Records") outrank this skill. Routing across machines: `docs/notes/machine-routing.md`.
The A_5 complex-kernel case (PR 1039) and the native-SDK tools (PR 1054) are on main; a PR number below cites where a fact
was introduced.

## Prerequisites

This skill drives the scripts, notes and records of the public repository gororoba-quantum. Work from a clone of it with
its Python environments built as `docs/PYTHON.md` describes, and an IQM Resonance account of your own, its token pair in a file outside
every checkout that `IQM_TOKENS_FILE` names.
"The approver" below is the person who answers for the account's spend: in gororoba-quantum the repository owner
(`AGENTS.md`, "Hardware services"); on an account of your own, you or whoever you answer to. A QRNG draw (`scripts/anu_qrng.py draw`) is one request to the ANU randomness service: the default source needs
an API key of your own with a monthly request quota, and `--source legacy` is keyless at one request a minute. A draw is a read
and no provider job: it needs no written case of its own, the case that takes a seed cites its draw file and index, and the
approver's rule for outside reads governs the request.

## Hard gates

- Every IQM job, mock or QPU, and every timeslot booking waits for the approver's word on a written case: what it measures,
  why a noise simulation cannot answer it, the QC, shots, circuits, expected billed seconds and credits, and the calibration set
  (`docs/notes/iqm/README.md`, "Submission"). Reads (`iqm_quantum_computers`, `iqm_quantum_computer`, `iqm_queue_availability`,
  `iqm_architecture`, `iqm_metrics`, `iqm_artifact`, `iqm_credit`, `iqm_tokens`, `iqm_job`, `iqm_job_artifact`, `iqm_timeslots`),
  local noise simulation and offline analysis need none.
- The approval names one `cases.json` sha256. `submit` refuses any other digest, and a rebuild (`build --live` reads the current
  calibration set) changes the digest, so a case rebuilt after approval needs a fresh approval
  (`scripts/iqm_jobs.py` `submit`; `results/iqm/proposals/a5-complex-kernel-garnet/CASE.md`, PR 1039).
- The credit ceiling is part of the approved bytes: `max_credits` per QC sits in the approved `cases.json`, and `--max-credits`
  repeats it. A charged job without a recorded ceiling, or with a different one, never posts (`iqm_jobs.submit`).
- Routing: a simulation of 14 qubits or fewer runs on Kaggle once the approver authorizes the hosted session, or under
  a standing rule for hosted sessions the approver has written for that account; 15 qubits wait for approval naming the
  substrate, and the case states why Aer cannot answer (`AGENTS.md`, "Routing"; README "Submission").
- Mock outcomes (`garnet:mock` bits are random) never enter an analysis, and an analysis excludes other case bytes and other
  calibration sets (`docs/notes/algebra_circuit_rules.md#hardware-probes`, last rule; README "Hardware", "Mocks").
- A new seed comes from a QRNG draw cited as draw file and index; a seed that reproduces a retained record keeps its value
  (`AGENTS.md`, "Seeds"; `scripts/iqm_complex_kernel_case.py` cites its draw).
- Never cancel a job this case did not submit; `iqm_cancel_job` asks every time (README "MCP"; `AGENTS.md` "Hardware services").
- Never read or print a token, and keep tokens, account ids and local absolute paths out of every commit, log and note. The token pair
  lives in a file outside every checkout, named by `IQM_TOKENS_FILE` (README "Account and credential").
- Never rerun `submit` for a job whose run directory holds `submission-state.json` or `submission-unconfirmed.json`: the job may
  exist; settle it from the job list, then `collect` (`iqm_jobs.refuse_earlier`, `post_job`).

## Environment

```sh
cd REPO_ROOT                                       # the gororoba-quantum worktree
export GLIBC_TUNABLES=glibc.rtld.optional_static_tls=4096
export IQM_TOKENS_FILE=TOKENS.json                 # names the {"access_token","refresh_token"} file; reread on every call
# PYTHON: the repository interpreter; iqm_jobs.py and iqm_platform.py import the standard library and iqm_records only
#         (iqm_jobs.py Usage; docs/notes/iqm/python-stack.md, intro); iqm_mcp_server.py runs on the system Python with mcp 2.3
# iqm-python: the iqm-resonance-stack interpreter (Python 3.13, iqm-client 36.0.0, qiskit 2.1.2); anything that transpiles,
#         compiles or simulates for IQM through iqm-client runs there, and it never shares the IBM interpreter
```

iqm-client 36.0.0 caps `qiskit<2.2`, `pydantic<2.13` and `packaging<25`, below the repository stack, so the two environments stay
apart; circuits cross as IQM JSON or QASM, never as pickled objects (README "Installation"; `python-stack.md`, "Integrations and
numerics"). Case builders under `scripts/iqm_*_case.py` import qiskit and qiskit-aer from the repository stack
(`scripts/iqm_complex_kernel_case.py` header, PR 1039); approved case bytes build in the pinned `iqm-pin` environment (`docs/PYTHON.md`, Defaults;
[references/pitfalls-and-incidents.md](references/pitfalls-and-incidents.md)).

## Procedure

1. **Question first.** Write the quantity, falsifier, ideal prediction and a matched control. Run the mutation test (replace the
   property's input and require the ideal observable to change), list contrast arms +, -, -, + within one job, add a null arm
   where the ideal odd part vanishes, and decide on the double difference
   (`docs/notes/algebra_circuit_rules.md#hardware-probes`). Compute exact integers classically first.
2. **Read the device and the balance** (free): `iqm_quantum_computer` (status, health, limits, price), `iqm_queue_availability`
   (pay-as-you-go windows; gaps are calibration), `iqm_credit` (balance and expiry). `submit` refuses a QC that is not
   `online` and `healthy`. Pass the returned `calibration_set_id` to `iqm_architecture` and `iqm_metrics` so related reads share one
   set (README "MCP"). Hardware numbers in the README are dated snapshots; read the live values for the submitting day.
3. **Pin the calibration set.** Garnet rotates its default set about daily and a retired set refuses a job, so a case pins
   `options.calibration_set_id` (a string for every QC, or a map per QC because the mock twin has its own sets) and is rebuilt with
   `--live` when the set changes. A case pools only with jobs of its own set (README "What the Garnet runs measured", "Calibration lifetime").
4. **Choose qubits from the live set.** Rank patches and exclude faulty qubits from calibration data and measured failures
   (`select_qubits`, `rank_stars` in the case builders); a retained exclusion is context, not a gate (references, "Measured Garnet facts").
5. **Build the case** (`iqm-circuit-case-v1`, [references/workflow-and-billing.md](references/workflow-and-billing.md)): native
   `prx`, `cz`, `measure` circuits as JSON, a `cases.json` with `qcs` `["garnet:mock","garnet"]`, per-job shots, options,
   `expected_seconds`, `max_credits` and (for a decision case) `prediction_sha256` bound to `prediction.json`. The two pilots build
   with `"$PYTHON" scripts/iqm_jobs.py build results/iqm/cases/NAME` and verify with `check`; every other case has its own
   builder with `build DIR [--live]` and `check DIR` modes.
6. **Price it** (workflow reference, "Pricing"): expected execution = the compile estimate less 1.6 s plus the fitted constant, per circuit-shot and per mid-circuit record terms; ceiling = `ceil(1.6 + expected_seconds) * price`; carry `max_credits` with margin above the corrected worst case and at
   least 1 s below the cancel threshold. The Emerald third-length job executed 9.505 s against an expected 3.9 to 4.4 billed seconds, so size an
   Emerald job or a new duration shape with margin the Garnet fits do not give.
7. **Written case.** Write `CASE.md` under `results/iqm/proposals/NAME/` (sections of the A_5 case: Question, Why a simulation cannot
   answer it, Mechanism, Operands and order, Estimators and the preregistered rule, Predictions and power, Cost, Steps before a
   submission, Falsifiers, Retention plan, Residual risk). Preregister readings, thresholds, void rules and the stopping rule;
   put the digest in it. Each mock job and each QPU job needs the approver's quoted approval of the digest (`submit` refuses an
   empty `--approval`); the A_5 case asks once for the mock run and once for the identical digest on Garnet.
8. **Mock twin first** (after the approval for the mock; 0 credits on `garnet:mock` and `emerald:mock`, so `--max-credits 0`;
   `sirius:mock` is priced at 0.67 per second): `submit --dry` prints every refusal and sends nothing, then a mock `submit` and
   `collect` prove the body, the acceptance and the compile estimate. Report acceptance and estimates only; rebuild with `--live`
   and ask again if the calibration set changed.
9. **QPU dry run, then submit** (after the quoted approval for Garnet; the same flags both times, `--dry` dropped for the send):
   ```sh
   HEX=$(sha256sum CASE_DIR/cases.json | cut -d' ' -f1)
   "$PYTHON" scripts/iqm_jobs.py submit CASE_DIR JOB --qc garnet --approval "QUOTE" \
     --approved-cases-sha256 "$HEX" --max-credits C --dry
   "$PYTHON" scripts/iqm_jobs.py submit CASE_DIR JOB --qc garnet --approval "QUOTE" \
     --approved-cases-sha256 "$HEX" --max-credits C
   ```
   The send copies the case to `results/iqm/runs/STAMP-QC-CASE-JOB/`, writes `submission-state.json` exclusively, reads the
   credit, posts to `/api/v1/jobs/{qc}/circuit` and writes `submission.json`.
10. **Collect at once.** `"$PYTHON" scripts/iqm_jobs.py collect RUN_DIR [--poll S --timeout S]` polls a priced job every 0.25 s and
    holds the ceiling: it cancels a job whose compiled estimate less 1.50 s exceeds the billed seconds the ceiling buys, or whose
    runtime comes within 1.0 s of them, and records `ceiling-cancel.json`. Start it right after `submit`. A directory with
    `submission.json` and no `results.json` is collected, never resubmitted.
11. **Validate before analysis.** `iqm_records.load_run` and `validate_run` (case schema and circuit digests, receipt binding, a
    terminal status on the same job, raw digests, shots as requested; under all-zeros heralding at most the requested shots and
    more than zero). A failed or cancelled job returns no measurements.
12. **Analyze** with the case's analyzer from the retained run files (`--replay` compares byte for byte), after the case's own
    pre-flight or sanity gates; read the null, drift, mutation and visibility checks it preregistered, with mock runs excluded.
13. **Retain and claim.** The run enters `docs/state/research_state.json` in the change that retains it; the claim is a later change
    with its evidence class and the prediction recorded before the run (`AGENTS.md` "Records").

## Decision rules

- **Garnet, Emerald or Sirius.** Garnet is the retained device (20 qubits, 0.50 credits per second, cz on all 30 couplers); Emerald
  (54 qubits, 0.75) has three retained QPU jobs (one cancelled) and a billing miss; Sirius (16 qubits around one resonator, 0.30, MOVE, CZ, MOVE) has
  none. A new Sirius circuit runs through MOVE routing and needs its own pricing evidence (README "Hardware").
- **Mock or QPU.** The mock answers format, acceptance and the compile estimate; its bits are random and its timing differs from the
  QPU (a mid-circuit measure compiles to 1.772 us on the mock against 1.096 us on set `be070414` of the QPU). Timing taken from the mock
  needs a QPU check (README "What the Garnet runs measured", "Schedule").
- **First-order observable.** An observable read near the equator moves at first order with gate over-rotation, axis error, residual Z
  after CZ and CZ conditional phase, which randomized benchmarking sees at second order. A prediction from `iqm_sim.py` bounds
  incoherent loss and readout only, so the case measures the coherent errors of its own qubits in the same job or randomizes
  them (README "Coherent error dominates first-order observables").
- **Shots and circuits.** Extra circuits cost no billed time beyond their shots on Garnet, so replicas, randomized compilations and
  readout calibrations share one job; the 100-circuit and 2,000,000-execution limits of Garnet and Sirius (1,000 and 5,000,000 on Emerald) and the cancel margin bound the size
  (README "What the Garnet runs measured", "Billing"; `iqm_complex_kernel_case.py` constants).
- **Reset and heralding.** Active reset shortens a shot from 316 us to 37.5 us and leaves QB1 6.8 percent excited against 0.65 percent
  passive; all-zeros heralding removes that excitation and keeps only passing shots (README "Reset"). Plan kept fractions
  from retained jobs, not from the request.
- **Native client.** Offline tools compare the native transpiler, readout inversion and wire bytes with the repository path and
  change no default ([references/native-sdk-tools.md](references/native-sdk-tools.md)).
- **Billing model.** A refit joins `BILLING_MODELS` only in the change that first sizes a case from it
  (README "Cost"; `docs/evidence/iqm-billing-v4/README.md`).

## References

[references/workflow-and-billing.md](references/workflow-and-billing.md), [references/native-sdk-tools.md](references/native-sdk-tools.md),
[references/pitfalls-and-incidents.md](references/pitfalls-and-incidents.md).

Paths that begin `references/` are relative to this procedure's directory; paths that begin `scripts/`, `docs/`, `results/`, `tests/`, `ci/` or `gororoba_quantum/` are those of the
gororoba-quantum clone. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
