# Collection and analysis

Facts: gororoba-quantum `docs/notes/ibm_quantum/machine-capabilities.md#6-retained-runs-by-machine` and `docs/notes/ibm_quantum/machine-capabilities.md#4-dynamic-circuits-and-timing`.

```sh
cd gororoba_quantum && "$PYTHON" live_run.py --collect RUN_DIR      # same GOROROBA_IBM_ACCOUNT as the submit
```

- `--collect` verifies the ledger and the archive (`isa.qpy`, or its sha256 pointer under `archives/`), recovers a response-lost
  job id from its recovery tags, retains `raw/JOB_ID/` before any parse, and replays each logical component under the calibration
  and Target history at its PUB's execution start. After `approved_run.sh` exit 4 or 5 it is the next command.
- Analysis separates the planning calibration from the execution calibration. A job that waited can run under another
  calibration; the collection records both.
- A readout pair in the job gives the confusion matrix of its own placements; the analysis reads the measured qubit of each
  clbit from `isa.qpy`, not from the plan.
- A statistic with a bias that depends on visibility is read with its interval, not its point value: an estimator that forces a
  value on blocks whose pairs align binds a claim only through the informative blocks (`results/live/PATHION_KERNEL_MAP_FINDINGS.md`).
- A qualification names the commit, the tree state, the inputs, the tool versions and the retained evidence.
