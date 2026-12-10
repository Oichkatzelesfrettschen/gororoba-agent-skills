---
name: orchestrate-claude-subagents
description: Decide whether and how a Claude Code session delegates to Claude subagents at the lowest token cost that still gets the result - the measured cost model, the choice between solo work, one worker, a worker with a verifier, a coordinator, a fork, a Workflow and an agent team, model and effort routing, lean agent definitions, briefs, an on-disk board, acceptance, and measuring a run against a written prediction. Use before launching any subagent beyond a single lookup, when asked to orchestrate, fan out or run a team of agents, or when subagent usage is high.
---

# Orchestrate Claude subagents

## Operating rule

Delegation buys a clean parent context and parallel wall-clock time, and it
pays for both in tokens. The parent owns scope, briefs, acceptance, tracked
edits and every operator-facing decision; a worker owns one bounded outcome,
writes the result files its brief names and returns its report in its reply. State lives on disk, because a conversation is
lost on a crash, a compaction or a handoff.

The operator's standing rules outrank every default here: any limit on
agent models, counts and budget in the instruction files, the repository guides and memory.
This skill authorizes nothing. On metered billing, the first launch waits for
a budget the operator states or has written down; without one the parent works
alone. An Opus or Fable worker, a fork, an agent
beyond the standing counts, nested spawning, a Workflow run and an agent
team each wait for the operator's explicit approval for that task.
External workers follow their own skill (`drive-external-agent-clis`).

## 1. Count the cost before the benefit

A subagent's spend has three terms, and each has its own lever:

| Term | What sets it | Lever |
|---|---|---|
| Context written | The starting context (tool listings, instruction files, brief) and everything the agent reads or produces afterwards, each written to the cache once | A lean definition; pointers instead of pasted content; narrow reading |
| Context reread | Every request rereads the whole context at the cache-read rate, and every tool call is a request | Fewer requests: a precise brief, batched commands, a `maxTurns` ceiling |
| Output | Thinking and text, billed at five times the input rate; set mostly by effort and by how hard the task is | Effort named per worker; bounded reports |

Measured shares here: output led the Opus prover (55 percent), rereads led
the Sonnet runs of 70 to 130 requests (45 to 56 percent), and writes led the
short Opus reviews (up to 49 percent). No single term is the cost; find the
leading one for the task at hand. Tables and unit:
[references/evidence.md](references/evidence.md).

- Measure, never estimate: `scripts/subagent-usage.sh SESSION_DIR` sums
  fresh input, cache writes, cache reads and output per subagent from the
  transcripts and prices them at list rates. The `subagent_tokens` figure of
  a completion notification is the context size at stop, not spend.
- `scripts/subagent-env.sh` prints the model override, the nesting and
  concurrency limits, and the size of the instruction files a default agent
  loads.

Do the work in the parent when any of these holds:

- a handful of tool calls or one shell command settles it;
- the parent already holds the context a worker would have to rebuild;
- the pieces share state, an interface or a file;
- the result needs back-and-forth with the operator.

Delegate when the work is self-contained, returns a short checkable result,
and either produces bulky intermediate output the parent never needs or runs
in parallel with other independent work.

## 2. Choose the shape

| Shape | Use when | Cost note |
|---|---|---|
| Parent alone | Section 1 says so | Baseline |
| One worker | One self-contained outcome with bulky reading or a long search | One fresh context |
| Worker plus verifier | An error is costly and an independent executable check exists (a proof step, an exact computation, a replayable record, or the figures and citations of a document recomputed and re-read from their sources) | Second context; pays only where the check can fail |
| Fork | The worker needs the parent's whole conversation, or several approaches start from one point | Shares the parent's prompt cache; runs on the parent's model |
| Coordinator agent | Three or more workers whose results need judgment between rounds while the parent does other work | A full extra context that rereads every report |
| Workflow script | The stages and fan-out are known in advance | The control flow costs no model tokens |
| Agent team | Workers must talk to each other | Documented at about seven times a standard session when teammates run in plan mode |

Start with the smallest shape that fits. A coordinator between the parent and
two workers is a third context that judges what the parent could judge: in
the one trial measured it took 28 percent of the run's spend and reported
that it added the board, the acceptance checks and one triage decision. A
single implementer launched and accepted by the parent then cost a quarter of
that run.

A waiting agent pays for each wake-up. A coordinator of six workers took 39
percent of a second trial, and most of that share was its whole context
written again after each idle wait longer than the 5-minute cache lifetime
(`references/evidence.md`). An agent that must wait does so in one bounded
blocking call or handles results in one batch; a parent that launches the
workers itself from brief files pays none of this.

Relay dispatch keeps a coordinator without nesting: it writes one brief file
per worker, ends its turn naming them, the parent launches each worker on a
pointer to its brief, and one message to the coordinator's agent ID resumes
it when the reports exist. A subagent does not hold `Agent` in every
session, so a run that plans nesting probes for the tool first. Across six
runs the coordinator took 20 to 53 percent of the dollars, the most where
its workers were cheapest or where it was resumed cold after its first
completion; a ceiling on its share is written in dollars at
per-model rates, since a share of tokens hides the price of the
coordinator's model.

## 3. Route model and effort

Name `model` on every launch. An omitted model resolves through the agent
definition, then `CLAUDE_CODE_SUBAGENT_MODEL`, then the parent's model, so an
unnamed worker can run on a model nobody chose.

| Work | Model | Effort |
|---|---|---|
| Lookup, extraction, classification, reading for one fact | haiku | low |
| Scoped implementation, a test, a routine check, verification by rerunning | sonnet | low to medium |
| Hard reasoning with judgment calls: a proof, a root cause, a design | opus | medium to high |
| Planning, decomposition, acceptance of hard results | the parent | as set |

Before a cascade of models, consider one stronger model at lower effort:
caches are per model, and a cheaper request that needs more requests to
finish is not cheaper. Per-model prices, limits, delegation tendencies and
the legacy line-up are in
[references/model-routing.md](references/model-routing.md); read it before
choosing a model for a new kind of task.

## 4. Cut the fixed context

The default `general-purpose` agent loads every tool listing and every
instruction file on each request. A custom agent definition with a narrow
`tools` list starts at under half of that, and one that also sets
`omitClaudeMd: true` starts at a small fraction.

- A reader, searcher or scratch-only computer takes a lean definition:
  narrow `tools`, `omitClaudeMd: true`, `model`, `effort`, `maxTurns`.
- `omitClaudeMd` strips the operator's rules. Use it only for a worker that
  changes no tracked file, and copy the rules it still needs into the brief.
- A worker that edits tracked files keeps the instruction files.
- Pass paths and section names, not pasted content; let the worker read the
  slice it needs.

Templates and the frontmatter fields are in
[references/agent-definitions.md](references/agent-definitions.md).

## 5. Write the brief

The brief is everything a worker gets; it sees no conversation, no memory
and no file the parent has read. Write it to a file and launch the worker
with a pointer to it. Use
[references/brief-template.md](references/brief-template.md). Each brief
states:

1. the outcome and what done looks like, as a check the parent can run,
   naming the gate tier that exercises the change when the pull-request
   checks skip it;
2. the operator's constraints and prohibitions, word for word, in their own
   section;
3. what the worker owns and what it must leave alone (one owner per file);
4. what it cannot cheaply find: notation, entry points, the two or three
   files to read first;
5. the exits: done, a counterexample or defect, or a stop report after a
   stated budget of attempts, with the strongest partial result;
6. the result files, their first status line, and a return message bounded
   in words (the final report is the return message: the harness refuses a
   subagent's write of a report file);
7. "spawn no subagents" unless the operator approved nesting for this task.

Before writing a spec, make the measurement or source check that decides
its design yourself; a worker that discovers the design fact late redoes the
work. Put what every worker of a run needs (how a fresh worktree is made
usable, which ledgers and gates the repository applies to a new file) in one
common-rules file that each brief names, and list every open policy choice
as decided or as "decide and report". Before the first launch, map each
question of the task to the slice that answers it; a question with no slice
costs a second round. A report that cites a local file by line records the
file's sha256 at read time. A report of mined citations goes to a
check that opens each cited line before anything is built on it: two runs
measured 4 wrong of 53 and one refuted claim in three reports.

Give open-ended work a decidable exit. A proof or a root cause can fail
because the problem is hard, so a stop report with a lemma is a result.

## 6. Keep the board on disk

One append-only file under the repository's ignored local directory, numbered
entries, written by the coordinating context only: each assignment (worker,
model, outcome, budget), each result (status line and report path), each
judgment, and each worker's measured usage. Before launch it records a
prediction of total spend and of which outcomes land, and the parent-alone
baseline. Refer to results by entry number and path; never paste one
worker's report into another's brief. A reader of the board alone can resume
the run. Template: [references/board-template.md](references/board-template.md).

## 7. Run it

- Launch independent workers in one message. Workers run in the background
  and their completion notifies the launcher; never poll a transcript.
- Keep working on what is independent of the delegated result. Do not redo a
  worker's task while it runs.
- Continue a worker with a message to its agent ID when its context helps
  and its cache is still warm (about five minutes since its last request);
  after that a resume writes the whole transcript to the cache again, so
  write a handoff file and start a fresh small agent. Start a fresh one for
  an independent opinion in any case. A name does not survive every
  restart; the ID in `subagents/agent-ID.meta.json` does.
- Tell an implementer to commit its branch before its first long step, and to
  push it where the operator's authorization covers that remote, since an
  unpushed branch has one copy.
- A worker cannot ask the operator anything. A decision it meets goes into its
  report, and the parent asks.

## 8. Accept the result

Acceptance costs a fraction of the work or the delegation lost money. Read
the status line and any conflict the worker reports between its brief and
what it found. Rerun the check the brief named. Inspect the diff of any edit,
since a summary omits small changes. Fix a small defect directly; send a
substantive gap back once to the same worker; take the work over when a
second round is unlikely to help. A verifier reports and the author fixes;
a verifier that rewrites puts two workers in one file.

## 9. Measure and record

After the run, `scripts/subagent-usage.sh` gives the spend per worker. Write
it on the board beside the prediction, with what each brief lacked, what
conflicted, and whether each layer earned its context. The deviation from
the prediction is the finding; record it in the project's trial memory so the
next run starts from it.

## References

- [references/evidence.md](references/evidence.md): the measurements, their
  unit and conditions, the sources examined, the conflicts between them and
  how each is resolved, and the open checks.
- [references/model-routing.md](references/model-routing.md): current and
  legacy line-up, prices, effort levels, delegation tendency per model.
- [references/agent-definitions.md](references/agent-definitions.md): lean
  worker definitions and the frontmatter that controls cost.
- [references/brief-template.md](references/brief-template.md),
  [references/board-template.md](references/board-template.md).
- `scripts/subagent-usage.sh`, `scripts/subagent-env.sh`.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
