# Job sizing and price

Facts: gororoba-quantum `docs/runbooks/quandela-credit-optimization.md#the-billing-rule` (price), `docs/runbooks/quandela-credit-optimization.md#planning-arithmetic` and
`docs/notes/quandela/belenos-capabilities.md#3-timing-and-price-laws` (seconds per shape, the coexisting timing fits). This file holds the order of the steps.

The free plan is metered in QPU seconds: 600 a month for Belenos and Ascella together (`docs/runbooks/quandela-credit-optimization.md#the-free-plan-in-seconds`).
Price a case in seconds against what is left of the month; `plan` still prints credits, the unit of the plan to 2026-11-28.

## Steps

1. Take t, the per-iteration seconds of the case's shape, from the timing table (`docs/notes/quandela/belenos-capabilities.md#3-timing-and-price-laws`). A shape no
   retained job ran gets its first job measured before the rest are planned.
2. k = floor(M x L / t), with L the platform's per-job limit and M the margin of the credit runbook. The note lists the coexisting
   fits of t; plan with the slowest and check the margin against L.
3. Raise samples per iteration while the job stays inside the margin; at one click per sample a sample costs almost nothing in
   credits and time. Under a coincidence filter the shots per sample set the acquisition time.
4. Set `max_shots` per iteration to the expected pass rate with headroom for shots that miss the photon filter; the largest one
   is the credit ceiling that the written case's `--max-credits` must cover (`plan` prices it in full).
5. Credits = J (price per job + price per shot x h x n), with J = ceil(N / k); seconds = J k t(n). The plan's `credit_ceiling`
   bounds the charge and predicts it only when the job uses its whole cap.

## Worked cases

Each retained shape, its t, k, samples, cap, seconds and credits are rows of `docs/notes/quandela/belenos-capabilities.md#5-what-we-can-program` (the "Retained run"
column names the directory under `results/quandela/runs/`). Read the cap of a worked case from its `cases.json`
(`max_shots` over iterations), never from memory; the price follows from that cap.

## When more iterations beat more samples

When the compiled-mesh error of the observable exceeds the binomial error (the mode-swap row of the same table), spend
iterations on compilation seeds. When binomial error dominates, spend the seconds on samples. Order the iterations with a
repeated seed at the first and last slot as the drift reference, replicate seeds at the repeats' mean slot, alternate the
contrasted conditions, and end on the spare iteration, since a cut at the limit loses the iteration in progress and bills the
ceiling.

## Credit and queue limits

The token's concurrency and the plan's monthly credits are in `docs/notes/quandela/belenos-capabilities.md#2-job-surface` and `docs/notes/quandela/README.md#explorer-plan-credits-and-notebooks`.
Read `qd_usage` before and after each job; a charge that departs from the billing rule is a change in the rule. The usage figure
the dashboard collector reads is cumulative over the token's jobs, not the month's draw.
