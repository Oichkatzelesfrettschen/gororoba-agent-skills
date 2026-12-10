# Model selection

Run `scripts/codex-models.sh` first. Every rule below keys on the cache's
description and tier text, not on a remembered slug.

## Decision table

| Task shape | Family by cache description | Effort to start | Speed tier |
|---|---|---|---|
| One scoped edit, warning fix, mechanical refactor, single acceptance command | "workhorse ... coding" (newest generation) | `low` | standard |
| Multi-file change, build-system repair, kernel or driver backport | "workhorse ... coding" | `medium`, `high` after a miss | standard; fast when the operator is waiting |
| Long autonomous program: many device and host steps, ledger upkeep, hours to days | "fast and affordable" | `high` | fast when wall-clock matters and the tier note shows no increased usage |
| Hard diagnosis, reverse engineering, architecture or design with few steps | "frontier ... most demanding" | `medium` or `high` | standard |
| Security analysis, binary or firmware decomposition, exploit-mitigation review, defensive tooling | "cybersecurity" | `medium` | as listed; the family may lack a fast tier |
| Comparison against an older behavior, or a newer slug the account rejects | "older generation" | match the newer run | standard |

## Effort ladder

Efforts run `low`, `medium`, `high`, `xhigh`, `max`, and `ultra` where the cache
lists them. Each step costs more time and tokens.

- Start at the lowest listed effort that holds the task shape above.
- Raise one step after an observed failure: a wrong root cause, a skipped
  gate, a shallow survey, a repeated failed approach.
- Lower one step when the agent finishes items correctly with time to spare.
- `plan_mode_reasoning_effort` in `config.toml` sets plan-mode effort
  separately; read it before relying on plan mode.

## Cost signals

- Speed tier text such as "2x speed, increased usage" spends more quota per
  token; "1.5x speed" without that note costs the same quota.
- A frontier family costs more per token than a workhorse or affordable
  family; reserve it for short, decisive work.
- Long programs multiply cost by runtime; prefer the affordable family at
  higher effort over a frontier family at lower effort for multi-hour goals.

## Question to the operator

Ask before launch when policy is silent, two families fit, the run is long, or
a frontier or increased-usage tier is under consideration. Use one batched
question, recommended option first, with the cache's own cost text:

```
Question: Which Codex model should run <task, expected duration>?
1. <slug> at <effort>, <tier> (Recommended) -- <cache description>; <tier cost note>
2. <slug> at <effort>, <tier> -- <cache description>; <tier cost note>
3. <slug> at <effort>, standard -- <why it is the cheaper fallback>
```

Record the answer as operator routing policy in memory when it generalizes
beyond the one task.
