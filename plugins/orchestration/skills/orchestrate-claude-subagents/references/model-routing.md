# Model routing for Claude subagents

Read the live line-up before relying on this table: the "Current Models" table of the
`claude-api` skill bundled with Claude Code (seen in 2.1.323), or `GET /v1/models` where a release lacks it. Figures below are the Anthropic
first-party list prices in that skill's cache dated 2026-11-03, per million
tokens. A subscription plan meters usage against plan limits rather than
dollars; the price ratios still rank the models by cost.

## Current line-up

| Alias in the Agent tool | Model ID | Input | Output | Context | Default effort | Positioning in Anthropic's documentation |
|---|---|---|---|---|---|---|
| `fable` | `claude-fable-5-2` | $8 | $40 | 1M | high | Most capable widely released model; demanding reasoning and long-horizon agentic work; early testers used it as planner and orchestrator for other models |
| `opus` | `claude-opus-5-5` | $4 | $20 | 1M | medium | The default model; complex architecture and multi-step reasoning |
| `sonnet` | `claude-sonnet-5-5` | $2 | $10 | 1M | high (levels recalibrated) | Speed and capability for everyday coding and agent work; handles most coding tasks |
| `haiku` | `claude-haiku-5-5` | $0.10 | $0.50 | 1M | medium | High-volume, latency-sensitive work: classification, routing, extraction, sub-agent tasks |

- Cache reads cost $0.20 on Fable 5.2 and Opus 5.5, $0.10 on Sonnet 5.5 and
  0.1 times the input rate on Haiku 5.5; 5-minute cache writes cost 1.25
  times input and 1-hour writes 2 times; output costs five times input on
  every row.
- Haiku 5.5 has a second rate card: $0.50 and $2.50 once a prompt passes
  100,000 tokens. An agent that starts with long instruction files and a full tool and MCP listing can begin above half of that
  threshold (54,616 tokens in the measurement of `evidence.md`),
  so a Haiku worker that reads large files crosses it; give it a lean
  definition and a narrow reading task.
- Thinking is always on for all four; effort is the only depth control. Opus
  5.5 and Haiku 5.5 default to `medium`, so a worker that needs depth names
  a higher level in its agent definition (`effort`).
- The price step between tiers is 2 times from Sonnet to Opus and from Opus
  to Fable, and 20 times from Haiku to Sonnet. At equal token counts a Haiku
  worker that needs three attempts still costs less than one Sonnet attempt,
  and a Sonnet worker that needs three attempts costs more than one Opus
  attempt.

## Delegation tendency by model (Anthropic's migration guidance)

| Model as lead | Documented tendency | Consequence for a brief or a coordinator prompt |
|---|---|---|
| Opus 4.6 | Strong preference for delegating | Legacy; restrict to parallel or independent work |
| Opus 4.7 | Fewer subagents by default | Legacy; state when to fan out |
| Opus 4.8 | Under-reaches for subagents, memory and custom tools | Legacy; trigger delegation explicitly |
| Opus 5 | Delegates more readily; verifies its own work unasked | Legacy; cap the spawn count; remove "verify with a subagent" lines |
| `opus` (the latest Opus; 5.5 when written) | Four breaking changes from Opus 5 (thinking cannot be disabled or given a token budget, forced tool choice returns 400, thinking blocks bound to their conversation, computer use only through `computer_toolset_20260801` except on Amazon Bedrock), text between tool calls returned in thinking blocks, and a default effort of `medium` | Launch current Opus by the alias, a full ID only to reproduce a legacy result; name effort explicitly; state a spawn ceiling and measure it on this model; re-test instructions carried over from older Opus versions |
| Fable 5.1 | Parallel subagents are dependable; asynchronous delegation outperforms spawn-and-block; fresh-context verifiers outperform self-critique | Launch without blocking; keep long-lived workers and message them |
| Fable 5.2 | Delegation follows the harness; at `xhigh` and `max` it used subagents to review its own work; follows cautious carried instructions closely | Say what a subagent costs first, then when it pays; prune stale cautions from briefs and boards |
| Sonnet 5.5 | Effort levels recalibrated; start at `medium` for agentic coding | Name effort; do not carry a Sonnet 5 setting over |
| Haiku 5.5 | Substantially better at instruction following and at running as a sub-agent than Haiku 4.5 | Fits narrow, well-specified worker tasks |

The lead model's tendency sets what the coordinator prompt must say. A
ceiling written as a number (agents in total, repair rounds) is the lever
that holds on every model.

## Routing rules

1. Route by the hardest judgment the worker must make, not by the size of
   the task. Reading a long file for one fact is Haiku work; a three-line
   proof step can be Opus work.
2. Lower effort before lowering the model for work that is hard but short;
   lower the model before lowering effort for work that is easy but long.
3. One model across the workers of a run shares one cached prefix among
   them; a cascade of three models keeps three caches.
4. The verifier of a hard result runs one tier below its author when the
   check is a rerun or a recomputation, and at the author's tier when the
   check is a judgment.
5. The advisor tool is a second opinion, not a worker; its model is at least
   as capable as the caller's, and a Fable 5.2 caller accepts only a Fable
   5.2 or Mythos 5.2 advisor.
6. A fork runs on the parent's model whatever the launch says.

## Legacy line-up

Listed in the 2026-11-03 cache as still served; access was
not tested. An alias always resolves to the current generation, so a legacy
model is reached only by its full ID in an agent definition's `model` field.

| Model ID | Input | Output | Context | Note |
|---|---|---|---|---|
| `claude-fable-5-1`, `claude-fable-5` | $10 | $50 | 1M | Superseded by Fable 5.2 at a lower price |
| `claude-opus-5` | $5 | $25 | 1M | Thinking can be disabled at `high` or below |
| `claude-opus-4-8`, `claude-opus-4-7`, `claude-opus-4-6` | $5 | $25 | 1M | Thinking off unless set; 4.6 lacks `xhigh` |
| `claude-sonnet-5` | $2 | $10 | 1M | No mid-conversation system messages |
| `claude-sonnet-4-6` | $3 | $15 | 1M | Costlier than Sonnet 5.5 |
| `claude-haiku-4-5` | $1 | $5 | 200K | Ten times the price of Haiku 5.5 with a fifth of the context |

No legacy model is cheaper than its successor, and three are costlier. A
legacy ID belongs in a worker definition only to reproduce an earlier result
or to obtain a reviewer from a different generation, and the report names
it. Prompts tuned for a legacy lead carry delegation lines that the current
models over-apply; review them before reuse.
