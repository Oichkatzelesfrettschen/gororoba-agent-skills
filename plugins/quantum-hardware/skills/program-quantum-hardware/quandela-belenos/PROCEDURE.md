Scope (formerly the `program-quandela-belenos` skill): Design, size, approve, plan, submit, collect, recover, validate and analyze Quandela Belenos jobs (qpu:belenos, sim:belenos, sim:slos, sim:sampling, qpu:ascella) through qd_platform.py and local Perceval SLOS - the 24-mode mesh, source modes against the light cone, iterated settings, heralds and postselection, mitigations, the routing-health gate and the price in QPU seconds. Use for photonic linear optics, mesh, source, detector or HOM physics, a photonic encoding of a matrix or hypercomplex block, or a Belenos result.

# Program Quandela Belenos

Belenos is one fixed mesh with few source modes, threshold detectors, a per-job time limit and a monthly allotment in QPU seconds.
Each setting costs seconds before its first sample, and samples cost little beside that, so choose the settings first, give each many samples, and let a
local simulation answer what the chip cannot add to.

Facts (chip, job fields, mitigations, timing, runner checks, primitives) live in gororoba-quantum
`docs/notes/quandela/belenos-capabilities.md`; every figure is read there, never copied here. Repository rules in gororoba-quantum `AGENTS.md` ("Hardware services",
"Seeds", "Records") outrank this skill. Routing across machines: `docs/notes/machine-routing.md`.

## Prerequisites

This skill drives the scripts, notes and records of the public repository gororoba-quantum. Work from a clone of it with
its Python environments built as `docs/PYTHON.md` describes, and a Quandela Cloud account of your own, its token in a file outside every checkout
that `QUANDELA_TOKEN_FILE` names.
"The approver" below is the person who answers for the account's spend: in gororoba-quantum the repository owner
(`AGENTS.md`, "Hardware services"); on an account of your own, you or whoever you answer to. A QRNG draw (`scripts/anu_qrng.py draw`) is one request to the ANU randomness service: the default source needs
an API key of your own with a monthly request quota, and `--source legacy` is keyless at one request a minute. A draw is a read
and no provider job: it needs no written case of its own, the case that takes a seed cites its draw file and index, and the
approver's rule for outside reads governs the request.

## Hard gates

- Every provider job, `sim:*` included, waits for the approver's approval of a written case: quantity, why a local
  simulation cannot answer it, backend, shots, and expected QPU seconds against the seconds left of the month. The free plan is metered in
  seconds (600 a month for Belenos and Ascella together, read 2026-12-22); simulators use none, and credits pay for nothing (offer record of 2026-11-30; no job has used credits since).
  `plan`, `review`, `observe`, `snapshot`, `runs`,
  usage and the platform reads need none.
- Results are licensed for the customer's internal needs, and the terms count them among confidential information (terms of 2026-11-15, Article 11.4 and the definitions), so a new run stays in private storage until
  Quandela confirms that it may be published, or the owner decides otherwise with the terms at hand. New analysis of the runs already public may be published (decided 2026-12-24).
  Use the console and the API alone, and never read the portal's script files (Articles 7.4, 10.2).
- A seed that explores a new mesh comes from a QRNG draw (`scripts/anu_qrng.py draw`); the case cites draw file and index. A
  seed that reproduces a known mesh keeps its identifier.
- The token lives in the file `QUANDELA_TOKEN_FILE` names, outside every checkout; no body, log or record carries it. Never call
  `perceval.serialization.deserialize` on service data; the runner decodes counts and meshes itself.
- Never cancel another worker's job. The token admits one running and one queued job
  (`docs/notes/quandela/belenos-capabilities.md#2-job-surface`).
- Never rerun `submit` on a case directory that holds `submission-state.json`; `recover` and a read of the job list come first.

## Environment

```sh
cd REPO_ROOT                                   # the gororoba-quantum worktree
export GLIBC_TUNABLES=glibc.rtld.optional_static_tls=4096
export QUANDELA_TOKEN_FILE=TOKEN_FILE_OUTSIDE_THE_CHECKOUT
# PYTHON: the Perceval interpreter of docs/PYTHON.md ("Quandela"); a system python3 without Perceval cannot run these scripts
```

`CASE_DIR` is `results/quandela/cases/SERIES/job-NN`, built by the series script (`cases.json` plus `circuit.json`); a job name
stays within the service's name limit (`docs/notes/quandela/belenos-capabilities.md#2-job-surface`).

## Procedure

1. **Question first.** Write the quantity, falsifier and ideal prediction. If an exact integer or rank answers it, compute it
   classically. A one-photon job shows classical-wave interference only; a nonclassical effect needs two or more photons in one
   block.
2. **Substrate** ([references/substrate-choice.md](references/substrate-choice.md)): local Perceval SLOS first and free; `sim:*`
   only to compare the server's compilation, as an approved case; `qpu:belenos` for the device.
3. **Encode.** A unitary on the mesh's modes through the full mesh; a contraction needs the Halmos dilation or a compression
   measured through a full-mesh unitary (`docs/notes/quandela/belenos-capabilities.md#5-what-we-can-program`). Photons enter only source modes. Check the circuit's
   unitary against the case to 1e-12 before anything else.
4. **Source mode against the cone** ([references/source-mode-and-cone.md](references/source-mode-and-cone.md)).
5. **Size the job** ([references/job-sizing-and-price.md](references/job-sizing-and-price.md)).
6. **Mitigation policy, explicit.** Omitting `mitigations` selects the server default; only `[]` fixes the policy. A one-photon
   case disables PhotonRecycling. DetectorBalancing and PhotonRecycling return corrected estimates, so their counts are no
   Bernoulli trials. CompilationAveraging needs an explicit `starting_seed` from a QRNG draw
   (`docs/notes/quandela/belenos-capabilities.md#mitigations-perceval-131-source`).
7. **Heralds and postselection.** The case script states the herald modes and their required pattern, passes them as the
   iteration's `postselect` and sets `min_detected_photons`. Compute the ideal heralded acceptance locally with the same
   `postselect` before pricing; coincidence samples cost many shots each (`docs/notes/quandela/belenos-capabilities.md#2-job-surface`, rows `min_detected_photons` and
   `postselect`), so the largest `max_shots` carries the price. A herald share is no filter on wrong events
   (`docs/design/belenos-herald-leak-analysis.md`). Port wiring examples: `docs/design/ascella-cz-process-tomography-case.md`
   and `docs/design/ascella-belenos-entanglement-teleportation.md`.
8. **Preregister** the five-line pre-flight (hypothesis; quantity with its primary-source definition; falsifier; predicted
   outcome with its budget; what each result changes), compare with every retained measurement of the same shape, and freeze
   readings, thresholds, void rules and stopping rule in `cases.json`.
9. **Surface check** (PR 1044): `"$PYTHON" scripts/qd_surface.py diff`; exit 1 means a field class or policy changed, so read the
   diff before planning. Run it after each maintenance window and before a mesh case.
10. **Plan** (read-only, builds the exact body):
    ```sh
    "$PYTHON" scripts/qd_platform.py plan CASE_DIR --platform qpu:belenos \
      --max-credits C --expected-seconds S --per-job-credits P [--admit-status STATUS]
    ```
    The three flags still read the credit prices of the earlier plan: `C` is the ceiling that `plan` prints and `P` is 1. `S` comes from the written case; `plan` and `submit` refuse a QPU job whose `S` exceeds the seconds left of the month, counting each open job with the platform's longest duration (300 s) and warning when only the cap exceeds them; `S` 0 states no duration, so the cap counts (`qd_platform.py month` prints what is used and left); `--admit-status` names a status besides `available` that the case admits
    (for example `running`). A refusal (absent `specs.architecture` on a mesh case, status `calibration`, `maintenance` or `unreachable`, a
    credit ceiling above `C`) is a finding to report, never a flag to bypass. Read the credit ceiling, the payload version basis,
    the architecture source and the HOM warning. The plan output goes to the approver with the written case; the next step waits
    for the answer.
11. **Submit** after the approver's approval, quoted verbatim:
    ```sh
    "$PYTHON" scripts/qd_platform.py submit CASE_DIR --platform qpu:belenos \
      --max-credits C --expected-seconds S --per-job-credits P --approval "QUOTE"
    ```
    It repeats `plan` under an `flock`, writes `submission-state.json` before the POST and refuses a directory that was
    submitted. An Ascella target-slot case adds `--reviewed-packet FILE --reviewed-sha256 DIGEST` (a packet written by
    `review CASE_DIR ... --out PACKET`). Put two jobs of one set back to back.
12. **Collect:** `"$PYTHON" scripts/qd_platform.py collect CASE_DIR [--poll 10 --timeout 1800]`. It retains `raw/result.json`
    before parsing. Watch by terminal status (`run-and-watch-long-jobs` of the orchestration plugin), never by a `pgrep -f` loop.
13. **Recover** a lost answer: `"$PYTHON" scripts/qd_platform.py recover CASE_DIR` writes `submission.json` only from a checkpoint
    in phase `posted`. A checkpoint in phase `post_outcome_unknown` has no job id: read the account's job list (the free
    `qd_usage` tool of `scripts/qd_mcp_server.py` and platform reads) for the case's job name, report what it shows, and leave the directory untouched. No runner
    command attaches a found job id to that checkpoint (open item for the approver).
14. **Validate before analysis** ([references/analysis-and-validation.md](references/analysis-and-validation.md)).
15. **Retain and claim.** A run stays in private storage while the publication hold of the hard gates stands. Once it may be public, it enters `docs/state/research_state.json` with the change that retains it; the claim that
    interprets it is a later change, with its evidence class.

## Decision rules

- **Openings, input modes and dark counts.** Open the job on another mesh than the one under test and drop that setting: an opening on mesh 29dc6ef8 at
  10,000 samples failed six times of six (`docs/evidence/quandela/opening-states/README.md`). Name one input mode at most, the one the circuit already uses; a job that switches between
  modes lost its routing on 2026-11-28 (`docs/design/belenos-input-override-case.md`). Before a send, compare the live dark counts with those of stored submissions: a chip in maintenance
  showed 42,900 a second in the mean of the detectors of qpu:ascella, against a mean of at most 2,827 in any of its 55 stored submissions, while HOM and g2 looked normal. The rule on openings is
  exploratory: 16 settings of one mesh in three jobs.
- **Local SLOS or QPU.** The QPU earns a job where the compiled mesh, heaters, detectors or photon source is the quantity.
- **Iterations or jobs.** Pack settings that differ only in parameters, budgets and seeds into one
  job; switching input modes in a job is unproved since 2026-11-28. Another circuit structure, photon filter or mitigation list needs another job.
- **Photons.** Coincident photons multiply shots per sample; read the measured ladder (`docs/notes/quandela/belenos-capabilities.md#5-what-we-can-program`).
- **Two-photon blocks.** Read HOM against the `hom_warning` floor at the plan; a two-photon claim says so.
- **Mesh variance.** A seed is a hardware setting; a comparison between meshes measures their variance with replicate seeds.
- **Routing health before mechanism.** A reading that depends on the compiled mesh starts with the routing-health gate
  (`docs/notes/quandela/belenos-capabilities.md#1-chip`, row "Routing-health gate"): the median `in_block_cone` and `tvd_cone_from_ideal` of the valid source-20
  entries lie inside the envelope of the retained baseline run, or every mechanism verdict is withheld
  ("routing collapsed, mechanisms unread"). The gate is a validity check added after the 2026-11-28 runs were read.
- **Cone floor.** Recount presences at 0.5, 1 and 2 times `NOISY_FLOOR`; a count that moves with the floor is no law.
- **Saturated counts.** Where every entry of every arm reaches the presence threshold, the binary indicator cannot see a
  contrast; compare raw clicks, with the overdispersion caveat (`docs/notes/quandela/belenos-capabilities.md#1-chip`, row "Continuous click contrast").
- **Absent architecture.** The service omits `specs.architecture` intermittently. A mesh case (`gate_form` "mesh", or a circuit
  that carries an architecture) is then refused by `live_mesh`. A seeded `qpu:belenos` case (`seeded_from` in the manifest) plans
  on the carried copy (`architecture_source` "carried", PR 1038), stamped with the time its couplers were last observed; that
  run fixes the server's compile model and leaves the physical routing unchecked, so the routing-health gate still applies.
- **Coupler states at collect** (PR 1038): `couplers_checked` "live-differ" and `compiled_couplers_checked` "differ" refuse the
  run; "unread" admits it with the state stated; a recollection keeps the more severe state.

- **Noise model before mechanism.** Run `scripts/qd_live_noise_sim.py` on a new run's entries: an entry no arm of the live-figure
  noise model reaches (job-16: observed tvd to 0.819 against predicted at most 0.157) is a routing or per-entry question, not
  a source or detector one. Cross-check a new mesh decoder with `qd_perceval_crosscheck.py`, and apply only offline
  mitigations that a `mitigations: []` run admits (`qd_offline_mitigation.py`)
  ([references/perceval-native-tools.md](references/perceval-native-tools.md)).

## Pitfalls

The rule and the record behind each: [references/pitfalls-and-incidents.md](references/pitfalls-and-incidents.md). Perceval's
own tools, commands and measured readings: [references/perceval-native-tools.md](references/perceval-native-tools.md).

Paths that begin `references/` are relative to this procedure's directory; paths that begin `scripts/`, `docs/`, `results/`, `tests/`, `ci/` or `gororoba_quantum/` are those of the
gororoba-quantum clone. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
