# Cost and queue

Facts: gororoba-quantum `docs/notes/quantum_inspire/tuna-17.md#cost-queue-and-pause` and `docs/notes/quantum_inspire/tuna-17.md#the-device-today-read-2026-11-28`; rules in `docs/notes/quantum_inspire/usage.md#queue-rules-the-faq-governs`
and `docs/notes/quantum_inspire/usage.md#pause-escalation`.

- **Job cost.** A fixed overhead plus a per-shot time, fitted in `docs/notes/quantum_inspire/tuna-17-run-design.md`; the device's limit
  per job and per batch is read from `qi_backend(7)` (`max_jobs_per_batch_job`, `batchjobs_per_queue_limit`).
- **Credits.** Retained jobs show `charged: 0`; read the ledger in `docs/evidence/quantum_inspire/usage.json` and the transaction
  ledger rules before assuming a charge (`docs/notes/quantum_inspire/usage.md#metered-usage-the-transaction-ledger`).
- **Policies.** `legacy` and `wave-v1` (`scripts/qi_platform_wave.py`, `HARDWARE_POLICIES`): batch size, queued batches and wave
  pause are the table of that module and of `docs/notes/quantum_inspire/tuna-17.md#cost-queue-and-pause`. `QI_HARDWARE_PAUSE_SECONDS` raises the pause ladder and
  never lowers it. The pause clock is account-wide across every `is_hardware` backend type, the Ry emulator included.
- **Retry.** A submit refused for the pause sleeps the reported remainder plus one second and retries; the tenth
  refusal in a row stops the series, so one batch gets at most nine retries (`scripts/qi_platform_wave.py`, `max_pause_refusals`); the refusal
  precedes the submission checkpoint, so a retry never duplicates a batch.
- **Session sharing.** Sessions on one account alternate hardware batches at pair boundaries; the pause guard counts every
  finished account job. Across hosts the local `SUBMIT_LOCK` does not hold; the lease route (`scripts/qi_platform_leased.py`)
  does (`docs/notes/quantum_inspire/usage.md#submit-lease`).
- **Wall clock.** Measured batch and series durations are in `docs/notes/quantum_inspire/tuna-17.md#measured-figures-from-the-retained-series`.
