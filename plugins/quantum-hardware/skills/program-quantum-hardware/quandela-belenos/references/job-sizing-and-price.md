# Job sizing and price

Facts: gororoba-quantum `docs/runbooks/quandela-credit-optimization.md#the-billing-rule` (price), `docs/runbooks/quandela-credit-optimization.md#planning-arithmetic` and
`docs/notes/quandela/belenos-capabilities.md#3-timing-and-price-laws` (seconds per shape, the coexisting timing fits). This file holds the order of the steps.

The free plan is metered in QPU seconds: 600 a month for Belenos and Ascella together (`docs/runbooks/quandela-credit-optimization.md#the-free-plan-in-seconds`).
Price a case in seconds against what is left of the month; `plan` checks those seconds and still prints credits, the unit of the plan to 2026-11-28.

## Steps

1. Take t, the per-iteration seconds of the case's shape, from the timing table (`docs/notes/quandela/belenos-capabilities.md#3-timing-and-price-laws`). A shape no
   retained job ran gets its first job measured before the rest are planned.
2. k = floor(M x L / t), with L the platform's per-job limit and M the margin of the cost runbook. The note lists the coexisting
   fits of t; plan with the slowest and check the margin against L.
3. Raise samples per iteration while the job stays inside the margin; at one click per sample a sample costs almost no
   time. Under a coincidence filter the shots per sample set the acquisition time.
4. Set `max_shots` per iteration to the expected pass rate with headroom for shots that miss the photon filter; the cap
   bounds the seconds of a setting whose events come slowly. `plan` still turns the largest cap into a credit ceiling, which `--max-credits` must cover and which pays for nothing.
5. Seconds = J k t(n), with J = ceil(N / k). `qd_platform.py month` prints the seconds used and left: 600 less the
   `duration_seconds` gained since the month began, or, once `month --left N` has stored the balance page's figure N, N less the
   seconds gained since that reading. `plan` and `submit` refuse a QPU job above what is left.

## Worked cases

Each retained shape, its t, k, samples, cap, seconds and credits are rows of `docs/notes/quandela/belenos-capabilities.md#5-what-we-can-program` (the "Retained run"
column names the directory under `results/quandela/runs/`). Read the cap of a worked case from its `cases.json`
(`max_shots` over iterations), never from memory; the price follows from that cap.

## When more iterations beat more samples

When the compiled-mesh error of the observable exceeds the binomial error (the mode-swap row of the same table), spend
iterations on compilation seeds. When binomial error dominates, spend the seconds on samples. Order the iterations with a
repeated seed at the first and last slot as the drift reference, replicate seeds at the repeats' mean slot, alternate the
contrasted conditions, and end on the spare iteration, since a cut at the limit loses the iteration in progress and still
costs the seconds run.

## Seconds and queue limits

The token's concurrency is in `docs/notes/quandela/belenos-capabilities.md#2-job-surface`.
Read `qd_usage` before and after each job; `duration_seconds` rises by the seconds the job ran, not by its cap (job 3733c348: 43 s under a cap of 90 s). The usage figure
the dashboard collector reads is cumulative over the token's jobs, not the month's draw.
