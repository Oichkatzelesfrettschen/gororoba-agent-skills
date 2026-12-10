# Evidence, sources and reconciliation

Every measurement here is one run (n = 1) on Claude Code 2.1.323 on
2026-11-14, on one workstation, in a multi-repository workspace with its
instruction files and MCP servers. Rerun `scripts/subagent-usage.sh` and
`scripts/subagent-env.sh` before relying on a figure after a client update or
a change to the instruction files.

## The unit

A transcript under `<session>/subagents/agent-<id>.jsonl` holds one `usage`
object per API request: `input_tokens` (fresh), `cache_creation_input_tokens`
(written, split into 5-minute and 1-hour writes under `cache_creation`),
`cache_read_input_tokens` (reread) and `output_tokens`.
`scripts/subagent-usage.sh` keeps one record per `requestId`, sums each
field, and prices the sum at the list rates of its dated table (`list_usd`).
The dollar column ranks agents and shows which term leads; a subscription
plan meters the same tokens against plan limits by a weighting the pages
read do not state.

The `subagent_tokens` figure of a completion notification is not spend. One
agent reported 60,434, then 61,345, then 61,816 across two resumes, while its
transcript summed to 61,447 written and 353,953 reread over seven requests:
the notification figure tracks the context size at stop.

## Measured

Fixed context of a first request, Haiku 5.5, prompt of one sentence:

| Agent | First-request context | Note |
|---|---|---|
| `general-purpose`, launched from the main session | 54,616 written | All tool listings, MCP listings and instruction files |
| `general-purpose`, launched by another Haiku agent | 34,984 written + 19,420 read | 19,420 tokens were shared with the launcher's cache |
| Custom agent, `tools: [Read]`, instruction files loaded | 24,062 written | Separate one-shot session (`claude -p --agents`) |
| Custom agent, `tools: [Read]`, `omitClaudeMd: true` | 3,892 written | Same session as the row above |

Reading: the instruction files of the measured workspace cost about 20,000 tokens per
request and the full tool and MCP listing about 30,000; a narrow definition
with the instruction files omitted starts 14 times smaller than the default
agent. `scripts/subagent-env.sh` counts 57,566 bytes of instruction files
for the workspace root, which the measured 20,000 tokens matches at about
2.9 bytes per token.

Whole runs in one research session (per agent, every cache write a 5-minute
write):

| Task | Model | Requests | Written | Reread | Output | List USD | Write / reread / output share |
|---|---|---|---|---|---|---|---|
| Nine reviews of one pull request each, with one advisor call | Opus 5.5 | 18 to 35 | 97k to 428k | 2.5M to 4.4M | 23k to 65k | 1.57 to 4.33 | 31-49 / 17-41 / 29-41 percent |
| Proof search on three coupled statements | Opus 5.5 | 20 | 138,034 | 2.37M | 71,937 | 2.60 | 27 / 18 / 55 |
| Coordinator of two workers | Opus 5.5 | 24 | 132,783 | 1.84M | 17,251 | 1.38 | 48 / 27 / 25 |
| Exact test, then stepwise check of two proofs | Sonnet 5.5 | 20 | 158,382 | 1.61M | 36,395 | 0.92 | 43 / 18 / 40 |
| Record producer: code, tests, a long computation (three runs) | Sonnet 5.5 | 72 to 131 | 273k to 346k | 17.9M to 26.7M | 117k to 145k | 3.79 to 4.81 | 14-22 / 45-56 / 30-34 |
| Capability probe, three short answers | Haiku 5.5 | 7 | 61,447 | 353,953 | 2,588 | 0.01 | 61 / 28 / 10 |

Reading:

- The leading term depends on the task. Output led the proof search, where
  the model thought at length; rereads led the long Sonnet runs, whose
  average context per request passed 200,000 tokens; writes led the short
  reviews, which read much and ran few requests.
- The average context per request ran from 82,000 (coordinator) to 253,000
  tokens (a producer). A default agent's 55,000-token start is therefore a
  large share of a short worker's context and a small share of a long one's;
  the lean definition pays most for short, narrow workers.
- Seventeen subagents of one two-day session cost 39.68 dollars at list
  rates; the three long Sonnet runs cost more than any Opus run.

The first coordinator trial (2026-11-14): an Opus 5.5 coordinator with an
Opus 5.5 prover and a Sonnet 5.5 verifier, three open mathematical
statements and one test with a certain endpoint, 28 minutes of wall time.

| Agent | List USD | Share |
|---|---|---|
| Prover | 2.60 | 53 percent |
| Coordinator | 1.38 | 28 percent |
| Verifier | 0.92 | 19 percent |

- Outcome: the test landed; two statements were proved and passed the
  verifier's stepwise check; the third was refuted by an exact
  counterexample on a locus the brief had not named. The prediction was at
  most one proof.
- The spend prediction (1.5 to 3 million tokens) was written in the
  notification unit and was not comparable with the result; the run cost
  4.90 dollars at list rates. A prediction is written in the unit of the
  script.
- The verifier found no defect. It reran every cited computation and read,
  without recomputing, the steps that cite theorems; the parent's review of
  those steps remains owed before the results count as proved.
- The coordinator's own account: it added the board, three acceptance
  checks and one decision not to launch a lookup. With two workers the
  parent could have done the same from the two completion messages.
- The briefs omitted a degenerate locus (the first doubling norm of the
  point equal to zero), which is where the refuted statement breaks. A
  brief for a universal statement names the degenerate cases to test first.
- The harness refused the coordinator's write of `report.md`, directing a
  subagent to return findings as text; workers' result files with other
  names were written. The final report is the
  return message, and the board holds the long form.
- Launching the coordinator on a pointer to a brief file worked; the
  coordinator wrote its workers' briefs as files in their directories.

The second run the same day used the shape "one worker, parent accepts": a
Sonnet 5.5 implementer on the default agent (it edited tracked files, so it
kept the instruction files) built a 600-line evidence producer, its record,
nine tests and a gate from a two-page brief.

| Agent | Requests | Written | Reread | Output | List USD |
|---|---|---|---|---|---|
| Implementer | 33 | 141,347 | 4.01M | 47,156 | 1.23 |

- Prediction: 60 to 110 requests and 3 to 6 dollars; actual 33 and 1.23.
  The estimate came from the earlier producer runs, whose briefs were
  looser; this brief named a model file to imitate, the five owned paths
  and the exact check commands, and the worker needed no second round.
- Acceptance took two shell calls: the named checks and the record replay.
  The one defect found was in the parent's own ledger edit.
- The parent wrote the prose (ledger rows, README) in parallel on files the
  worker did not own, and each side committed by path.

The coordinator trial with six workers (2026-11-14, a second research
session): an Opus 5.5 coordinator launched from a brief file, three Haiku 5.5
readers (source mining), two Sonnet 5.5 computation workers on a remote
workstation, and one Opus 5.5 verifier after them; one round, 62 minutes of
wall time.

| Agent | Model | Requests | Written | Reread | Output | List USD | Share |
|---|---|---|---|---|---|---|---|
| Spawn probe (`date`) | Haiku 5.5 | 2 | 37,980 | 73,837 | 220 | 0.01 | |
| Three readers, each | Haiku 5.5 | 8 to 15 | 80k to 101k | 0.56M to 1.09M | 18k to 19k | 0.03 | 1 percent together |
| Computation, structure tests | Sonnet 5.5 | 38 | 108,590 | 3.81M | 35,408 | 1.01 | 9 percent |
| Computation, block counts | Sonnet 5.5 | 44 | 413,158 | 6.87M | 103,899 | 2.76 | 25 percent |
| Verifier | Opus 5.5 | 45 | 171,278 | 6.10M | 44,310 | 2.96 | 26 percent |
| Coordinator | Opus 5.5 | 48 | 521,328 | 4.95M | 40,643 | 4.41 | 39 percent |

- Outcome: of the five worker deliverables the verifier accepted one as
  written and four with corrections (one refuted claim, five figures no log
  carried, line numbers off by one or two). It recomputed the structure
  results and the block counts by another route and they held; the
  evaluation ranks of the 24 largest blocks rest on the worker's own two
  methods, since the verifier's cross-check there could only bound a rank
  from below. Nobody checked the verifier. The run cost 11.24 dollars at
  list rates; the same token counts for the five worker items at Opus rates
  come to 10.46 dollars, so the arrangement broke even on spend and bought
  parallel wall time and the independent check.
- The coordinator's share rose with more workers (39 percent against 28).
  About 396,000 of its 521,000 written tokens were four rewrites of its whole
  context (91,000 to 113,000 tokens each), one per wake-up that followed more
  than five idle minutes: the 5-minute cache had expired while it waited for
  a worker. About 2 dollars of its 4.41 paid for waking up. A worker resumed
  by a message after an idle wait rewrote 207,000 of its 413,000 the same
  way. The cost of waiting is context size times the number of wake-ups
  after the cache lifetime.
- The pass criterion written before the launch held on deliverables (all
  five worker items accepted, four of them with corrections) and failed on
  overhead (39 percent against a ceiling of 25). Its token ceiling was written in the notification
  unit and could not be compared, the same defect as the first trial's
  prediction.
- The Haiku readers cost 0.03 dollars each for 10 to 25 cited rows; the
  verifier's quote and line checks of their reports were mechanical work at
  Opus rates, about half of its 2.96 dollars by the coordinator's estimate.
- Sources moved under the run three times: the parent merged the pull
  request whose worktree the computation briefs named and removed that
  worktree, a memory entry one reader had quoted changed,
  and a skill file changed. A brief that cites a source by
  repository-relative path plus commit or sha256 survives all three; a
  parent finishes or freezes its own landing before it launches workers
  that read the branch.
- The coordinator ended its turn while workers still ran and resumed on each
  completion; the parent saw a `completed` notification for it more than
  once, and the last one carries the report.
- The harness refused the coordinator's `REPORT.md` again; the parent saved
  the return message under that name.
- Rule deviations, each self-reported or found by the coordinator: one
  foreground job outside tmux, two jobs started under the brief's
  free-memory threshold, one read-only `git log` under a no-git rule, one
  stray file. None reached a protected process or a tracked file.
- One computation stayed `not run` after three out-of-memory attempts at
  the brief's memory cap; the worker stopped there and reported it.

Two further coordinator runs of 2026-11-14, reported by the sessions that
ran them (their notes and boards stay with those sessions):

A quantum-case run: an Opus 5.5 orchestrator with two Sonnet 5.5
implementers, two Haiku 5.5 miners, one Opus 5.5 falsifier and two fix
rounds. Spend from the transcripts at list rates:

| Worker | Model | Requests | Reread | Written | Output | List USD |
|---|---|---|---|---|---|---|
| Implementer A | Sonnet 5.5 | 85 | 17.58M | 287k | 104k | 3.52 |
| Implementer B | Sonnet 5.5 | 79 | 17.88M | 299k | 117k | about 3.7 |
| Two miners | Haiku 5.5 | 34 and 39 | 4.65M and 5.47M | 191k and 242k | 52k and 74k | 0.10 and 0.12 |
| Falsifier | Opus 5.5 | 71 | 10.66M | 204k | 81k | about 4.7 |
| Fix round, fresh agent from a handoff file | Haiku 5.5 | 45 | 4.24M | 127k | 35k | about 0.08 |
| Fix round, the first implementer resumed | Sonnet 5.5 | 27 | 8.89M | 349k | 39k | about 2.03 |
| Orchestrator, to its 110th request | Opus 5.5 | 110 | 25.18M | 308k | 99k | about 9.4 |

- The orchestrator took about 40 percent of a run of about 23.6 dollars.
  Three one-round coordinator runs now read 28, 39 and 40 percent; the
  two runs recorded below read 20 and 46.
- Resume against fresh start: the resumed implementer wrote 349,000 tokens
  to cache a 300,000-token transcript again, since its cache had expired
  during a 40-minute review, and then reread about 330,000 per request. The
  fresh agent with a one-page handoff started near the fixed context. In
  price-neutral units the two cost about 1.5 and 0.76 on tasks of different
  size, a factor near 2; the rest of the 25-fold dollar gap is the model
  price.
- Miner citations: the falsifier opened 53 cited rows of the two miners and
  found 4 wrong (7.5 percent). The six-worker trial above found one refuted
  claim and several shifted line numbers in three miner reports.
- The parent's reading of a miner ledger (2026-11-15, two Sonnet miners,
  359 rows, 6.35 dollars): tables the parent first wrote from rows cut to
  a few hundred characters and from the miners' summary messages named
  the wrong source in 3 of 22 Rocq attributions and 1 of 24 Lean ones,
  while the miners' own rows held at every line opened. The error came
  from the shortened view, so the check opens the cited line itself.
- Rereads led both implementers (17.6M and 17.9M over about 80 requests
  against under 0.3M written), so the count of requests sets their cost and
  a spec that removes discovery requests is the lever.
- The orchestrator made the measurement that decided the design before it
  wrote the spec; its account names this as the step that kept both
  implementers from rework.
- `scripts/subagent-usage.sh` stopped on two of six transcripts whose lines
  its jq step rejected; those two were summed by a tolerant reader.
- A Codex reviewer in a read-only sandbox cannot write its report file; its
  brief ends with "print the report as your answer".

A kernel and host-tool run in another repository: an Opus 5.5 orchestrator
with three implementers (Sonnet, Opus, Sonnet), three draft pull requests,
each green on hosted checks and accepted on the first hand-back, over two
rounds. Spend from the transcripts at list rates:

| Agent | Model | Requests | Written | Reread | Output | List USD |
|---|---|---|---|---|---|---|
| Orchestrator | Opus 5.5 | 71 | 904,174 | 11.85M | 60,878 | 8.11 |
| Implementer A | Sonnet 5.5 | 97 | 487,640 | 18.75M | 100,998 | 4.10 |
| Implementer B | Opus 5.5 | 188 | 754,771 | 52.94M | 164,321 | 17.65 |
| Implementer C | Sonnet 5.5 | 180 | 913,067 | 63.07M | 254,683 | 11.14 |

The four sum to 41.00 dollars, the orchestrator 20 percent. Wall time was
about one hour against an estimated two in sequence. The completion
notifications of the first round read 250,516, 374,037 and 446,958 tokens
for the children and 206,081 for the orchestrator, which shows again that
the notification figure is not spend.

- A defect the run missed: the full gate tier, which pull-request checks
  skip, later failed on a test fixture that one implementer's layout change
  left behind. Neither the child nor the orchestrator had run that tier. A
  brief names the gate tier that exercises the change; "hosted checks green"
  is the admission gate only.
- The orchestrator's account: it paid for itself narrowly, in wall time; the
  value was its check of three design facts before the briefs (which found
  two existing known-bad test cases the change would invert), not the
  fan-out.
- What worked: one design-basis file as the only specification, one owner
  per file, acceptance by reading the diff and rerunning one decisive
  command per pull request (about ten tool calls each), a draft pull
  request right after the first commit, and one `flock` build lock across
  agents.
- What the briefs lacked, by the children's accounts: facts of a fresh
  worktree (a build that must precede a flash step, a vendor tree set up per
  worktree), a ledger row the repository requires for each new C file, a
  gate that skips some file types, and policy choices each child had to
  settle alone (precedence between duplicate files, output names, error
  taxonomy).

A two-round research-and-design run by relay (2026-11-14, a third research
session): an Opus 5.5 coordinator launched from a brief file, three Haiku 5.5
readers, two Sonnet 5.5 web researchers and one Opus 5.5 verifier of the
coordinator's draft; three coordinator turns, two worker rounds, about 35
minutes of wall time. A Haiku probe in that session listed no `Agent` tool,
so the coordinator wrote one brief file per worker (first line `model: ...`)
and ended its turn naming them, the parent launched each worker on a pointer
to its brief, and one message to the coordinator's agent ID resumed it when
the reports existed.

| Agent | Model | Requests | Written | Reread | Output | List USD | Share |
|---|---|---|---|---|---|---|---|
| Reader A | Haiku 5.5 | 26 | 98,219 | 2.18M | 19,337 | 0.04 | |
| Reader B | Haiku 5.5 | 8 | 58,185 | 0.50M | 7,823 | 0.02 | |
| Reader C | Haiku 5.5 | 7 | 89,836 | 0.49M | 27,329 | 0.03 | 2 percent, the three readers |
| Web prior art | Sonnet 5.5 | 15 | 79,993 | 1.23M | 15,627 | 0.48 | 8 percent |
| Public orchestration projects | Sonnet 5.5 | 21 | 102,246 | 1.96M | 19,791 | 0.65 | 11 percent |
| Verifier of the design draft | Opus 5.5 | 30 | 121,450 | 3.25M | 32,369 | 1.90 | 33 percent |
| Coordinator | Opus 5.5 | 28 | 236,402 | 3.06M | 43,800 | 2.67 | 46 percent |

- The run cost 5.79 dollars at list rates. The coordinator's share is the
  highest of the five coordinator runs recorded here (28, 39, 40, 20 and 46
  percent), on the cheapest run: its workers were short, so its own reading
  of six reports and its two drafts were most of the spend. The share of a
  coordinator rises as its workers get cheaper.
- The pass test was written before launch with four criteria. Parent
  context passed: three coordinator messages of at most 25 lines and seven
  worker messages of at most 5 lines, about 3,000 tokens. Defects passed on
  the parent's sample. Net cost passed in the notification unit (413,683
  against 700,000), which again could not be compared with spend. The
  coordinator's share failed its ceiling of 35 percent in dollars and passed
  it in tokens (19 percent of processed tokens), since Opus tokens cost more
  than the workers': a share test is written in dollars with per-model
  rates.
- Relay dispatch cost the parent one launch call per worker and one message
  per round, and removed the coordinator's wake-ups: it wrote 236,000 tokens
  over three turns against 521,000 for the coordinator above that woke once
  per completion.
- The verifier found the one decision-changing defect, in the coordinator's
  own draft: a cache-read multiplier of 0.1 applied to every model, where the
  pricing page read that day gives 0.025 for Fable 5.2 and 0.05 for Opus 5.5
  and Sonnet 5.5. It also found two citations that had drifted
  in a file edited during the run. The coordinator's spot-checks had
  passed both. The check here was a recomputation and a re-read of sources,
  on a design document.
- The digest reader lost its per-slice check: it cost 55,700 tokens net of
  the fixed context against an inline estimate of 15,000, because the
  coordinator already held two of the five files. Section 1's rule, with a
  number.
- The coordinator held one Sonnet worker back as not worth its fixed
  context, then needed it in a second round because one of the operator's
  questions mapped to no slice. A coverage check, each question of the task
  to a slice, belongs before the first launch.
- One reader made 27 tool calls in 26 requests. Independent calls sent in
  one request are the untested lever on its reread term.
- The coordinator's closing `advisor` call was rate-limited; the final
  document had the verifier and the parent, and no advisor.

Other facts measured the same day:

- A `general-purpose` subagent holds `Agent` (models `sonnet`, `opus`,
  `haiku`, `fable`), `advisor`, Bash and Write; it has no task list and
  cannot ask the operator a question. `SendMessage` is a deferred tool there.
- A nested launch works; the child's report returns to its launcher as a
  message, and the notification points at that message.
- Conflict, unresolved: in a third session the same day, on the same client
  with `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` unset, a `general-purpose`
  Haiku probe listed Bash, Edit, Read, Write, Skill, ToolSearch, Artifact,
  `advisor` and deferred `SendMessage`, `WebFetch` and `WebSearch`, and no
  `Agent`, `Task`, `Workflow` or task-list tool. That parent ran Fable 5.2.
  Which difference between the two sessions removes the tool (parent model,
  permission mode, or an error in one probe's listing) is not established,
  so a run that plans nesting probes for `Agent` first and falls back to
  relay dispatch.
- With `CLAUDE_CODE_SUBAGENT_MODEL=sonnet` set, a launch that names `haiku`
  runs `claude-haiku-5-5`, as the documented resolution order states.
- A coordinator on Opus 5.5 ran at effort `medium` and its Sonnet 5.5 worker
  at `high`: each took its model's default, since neither launch named one.
- A worker interrupted by a host shutdown keeps its unpushed commits in its
  worktree, and a message to its agent ID resumes it from its transcript.

A twelve-item mathematics run with a coordinator, then a two-worker follow-up
without one (2026-11-14 to 2026-11-15, one research session, one repository).
Run one: an Opus 5.5 coordinator that held `Agent` launched four Sonnet 5.5
provers and six Haiku 5.5 workers (two scoped tasks, four verifiers by rerun)
from brief files; every computation ran on two remote
machines, since the launching host was kept free of jobs. The parent
launched one Sonnet literature reader beside it. The coordinator was then
resumed three times for a closing round, a reviewer's four findings and a
remote rerun.

| Agent | Model | Requests | Written | Reread | Output | List USD |
|---|---|---|---|---|---|---|
| Coordinator | Opus 5.5 | 225 | 1,217,341 | 67.59M | 184,126 | 23.29 |
| Prover A | Sonnet 5.5 | 45 | 217,299 | 6.88M | 93,488 | 2.17 |
| Prover B | Sonnet 5.5 | 68 | 274,350 | 13.47M | 119,599 | 3.23 |
| Prover C | Sonnet 5.5 | 91 | 485,833 | 20.12M | 215,113 | 5.38 |
| Prover D | Sonnet 5.5 | 120 | 547,041 | 26.97M | 189,835 | 5.96 |
| Literature reader | Sonnet 5.5 | 68 | 358,221 | 14.62M | 91,680 | 3.27 |
| Six scoped workers and verifiers | Haiku 5.5 | 174 | 1,157,836 | 15.21M | 203,034 | 0.40 |

The run cost 43.70 dollars against a written prediction of 25 to 60, and
the coordinator took 53 percent against a predicted ceiling of 40.

- The share was 38 percent (10.35 of 27.49 dollars) when the workers
  finished and 53 percent after the three resumes: each resume wrote a cold
  context of 350,000 to 470,000 tokens to the cache again, and the three
  cost about 13 dollars for one closing round, four small fixes and one
  rerun. A resume of a large coordinator costs more than the fix it carries.
  After a coordinator's first completion the parent makes the later edits
  itself.
- Outcomes against the prediction: ten of twelve items settled, six of them
  proved beyond what was predicted, one predicted statement refuted with the
  corrected statement proved, one split into a proved part and an open row.
  The four provers cost 16.74 dollars and the six Haiku workers 0.40.
- What the briefs lacked, by the board: the path of the pinned environment
  on the remote machine; a minimal file list for a remote copy (one worker
  spent 50 minutes copying 8.5 GB trees); and three predictions in one
  brief that the worker refuted.
- The parent's own acceptance filled a remote disk with one full
  checkout per acceptance check. One remote checkout per context, reused by
  fetch and checkout, is the rule for the parent as for a worker.
- Rule breaches by workers under a brief that copied the operator's rules: a
  `find /` and two archive commands on a host the brief ruled out, remote runs
  outside the required lock wrapper, a forced recursive delete of the
  worker's own remote copy, and one worker that loaded three of the seven
  skills its brief named. A prohibition in a brief is checked by the
  coordinating context, in the transcript or on the host, and is not
  enforced by its presence.
- The literature slice ran first on Haiku over abstracts and returned too
  little; the Sonnet pass over full texts closed one open clause from two
  existing ledger rows. A slice that decides a claim reads full texts.
- Review after acceptance found defects that neither the workers, the
  verifiers nor the coordinator had: four by a local reviewer of another
  model family (one of them a gate that accepted a failed process), two by
  the hosted reviewer and four by a second hosted reviewer.

Run two, the follow-up on three open items: the parent proved one item
itself and launched two Sonnet 5.5 workers from brief files with a common
rules file, with no coordinator.

| Agent | Model | Requests | Written | Reread | Output | List USD |
|---|---|---|---|---|---|---|
| Worker A | Sonnet 5.5 | 45 | 243,099 | 7.57M | 97,302 | 2.34 |
| Worker B | Sonnet 5.5 | 47 | 287,460 | 8.84M | 143,009 | 3.03 |

- The two cost 5.37 dollars against a prediction of 8 to 16, and all three
  items landed as predicted or better (one proved, one certified by an
  interval computation, one proved in four rows). Acceptance was a reading
  of the two decisive arguments and a rerun of each check and test file in
  the parent's own remote checkout.
- One hosted lane failed after acceptance: a worker ran the type checker on
  its producer and not on its test, because the brief named the checker for
  the producer path and not the repository's own lane command. A brief names
  the lane command that the pull request runs.
- Review again found what acceptance had not: three findings by the local
  reviewer and one each by the two hosted reviewers, all confirmed against
  the source, among them a test that compared two pinned tables and a
  function that accepted an argument for which its certificate is void.
- A stop of a machine shared with another session reads its sessions and
  processes immediately before the stop; an older check can miss jobs
  started since.

## Sources examined

| Source | Read on | Used for |
|---|---|---|
| Claude Code documentation, "Create custom subagents" (`code.claude.com/docs/en/sub-agents`), whole page | 2026-11-14 | Frontmatter fields, model resolution, nesting depth, forks, resume, concurrency |
| Claude Code documentation, "Manage costs effectively" (`.../costs`) | 2026-11-14 | Agent-team multiplier, why usage climbs, reduction levers |
| `claude-api` skill bundled with Claude Code 2.1.323: model table (cache of 2026-11-03), `shared/model-migration.md`, `shared/cost-optimization.md` | 2026-11-14 | Line-up, prices, effort guidance, per-model delegation behavior |
| Anthropic engineering, "How we built our multi-agent research system" | 2026-11-14 | Task fit, brief contents, effort scaling, filesystem outputs |
| agy 1.5.5 built-in skills `native_swarm` and `swarm_monitor` | 2026-11-14 | Coordinator, verifier and stall-monitor roles, the board |
| `keli-wen/agy-staff`, `agy-lead` and `agy-staffer` skills | 2026-11-14 | Ideas taken, in this skill's own words: a lead role, constraints handed on word for word, assessable results |
| `oaustegard/claude-skills`, `orchestrating-skills` architecture note | 2026-11-14 | Reflexive spawning, context slices |
| `parcadei/continuous-claude-v3`, `agent-orchestration` skill | 2026-11-14 | Parent-context preservation (repository last pushed 2026-01) |
| `psycoder-sup/.claude`, `skills/orchestrate/SKILL.md` | 2026-11-14 | Refusal of orchestration when no wave holds two parallel workers; its own logs put the orchestrator near 77 percent of output tokens |
| `rodrigorjsf/agent-engineering-toolkit`, `plugins/orchestrate` | 2026-11-14 | Worker status read only from a validated result envelope |
| agy 1.5.5 embedded teamwork prompts beyond `native_swarm` (read from the installed binary's strings) | 2026-11-14 | Handoff report of observation, logic chain, caveats, conclusion and verification method; a worker with no file write for 30 minutes marked stuck; the ladder retry, replace, escalate |

Not examined: Anthropic's "Building effective agents" post, the agent-teams
and workflows pages of the Claude Code documentation, and any benchmark of
the Claude 5 models as orchestrators. Web search on 2026-11-14 returned no
routing guidance written for the Claude 5 line-up; third-party articles on
subagent cost described the 4.5 generation and are not used here.

## What each source contributes, and where they conflict

| Question | Positions | Resolution in the skill |
|---|---|---|
| Delegate by default? | agy-staff and continuous-claude-v3: delegate substantive work to protect the lead's context. Opus 5 guidance and `orchestrating-skills`: delegate rarely; reflexive spawning wastes tokens. Fable 5.1 guidance: delegate frequently, asynchronously | Delegation is decided per task by section 1's test. The parent's context is one cost among two; the worker's written, reread and output tokens are the other, and seventeen measured runs cost 0.92 to 4.81 dollars each at list rates |
| Verify with a second agent? | Opus 5 guidance: remove verification subagents, the model verifies itself. Fable 5.1 guidance: fresh-context verifiers outperform self-critique. agy: one verifier per two to four workers | A verifier is added only where an error is costly and an independent executable check exists. Routine code is verified by the parent rerunning the named check |
| Who coordinates? | agy: a coordinator that does no technical work, plus a monitor and a narrator. Antigravity write-ups: the primary thread orchestrates, to avoid double orchestration. Anthropic research system: one lead | The parent coordinates. A coordinator agent is a separate shape with its own cost, justified by three or more workers and judgment between rounds. Completion notifications replace the monitor; no narrator |
| Which model for workers? | agy: every worker on the coordinator's model unless the user says otherwise. Claude Code cost page: Sonnet for most work, Haiku for simple subagents. Cost guide: measure the top model at lower effort before a cascade | Route by the hardest judgment in the task, name the model on every launch, and prefer one model per run where the tasks allow, since caches are per model |
| How much context does a worker get? | Research system: objective, output format, tools and sources, boundaries. `orchestrating-skills`: pass slices, not the whole context. Fork documentation: a fork inherits everything and shares the cache | A fresh worker gets a brief with pointers and a lean definition; a fork is chosen when the brief would have to restate most of the conversation |
| Blocking or asynchronous? | Research system: synchronous, with bottlenecks noted. Fable 5.1 guidance: non-blocking finishes sooner at similar cost. Claude Code: main-conversation subagents start in the background | Launch, continue independent work, act on the notification |
| How results travel | Research system: workers write to a filesystem and pass references. agy: cite board entries by number, never paste | Report files and an append-only board; a bounded return message |
| How many agents? | Research system: 1 agent for a fact, 2 to 4 for a comparison, more than 10 for complex research. Opus 5 guidance: one where one suffices. Cost page: usage is roughly proportional to team size | The operator's standing counts are ceilings; count the pieces that are independent and sizeable, and launch that many |
| Cautions that accumulate | Fable 5.2 guidance: carried "never" rules and reviewer conditions make workers hold routine work | A brief copies the operator's rules that apply and names the steps that need no approval; the board is pruned of stale cautions at each new run |

## Open checks

- The value of a coordinator layer across several rounds: measured once, on
  a two-round research run by relay, at 46 percent of 5.79 dollars; what it
  bought was a parent context of about 3,000 tokens. Six runs put the layer
  at 20 to 53 percent of spend, the highest after three resumes of a cold
  coordinator. A Sonnet coordinator on the same brief, to
  see whether the share falls at equal quality: not measured.
- Whether a `general-purpose` subagent holds `Agent`: two sessions of one
  day disagree (see "Other facts"). The cheapest test is the same one-line
  probe under each parent model.
- A brief rule that batches independent tool calls into one request, against
  the reader that used 26 requests for 27 calls: not measured.
- A coordinator that waits in one blocking call or wakes once per batch of
  results, against one woken per result: not measured.
- A scripted or Haiku check of quotes and line numbers, with Opus kept for
  recomputation: not measured.
- `scripts/subagent-usage.sh` on a transcript with a line jq rejects: it
  stops; a tolerant reader is owed.
- Whether a lean definition under `omitClaudeMd` changes result quality on
  reading and verification tasks: not measured.
- How a subscription plan weights cache reads against plan limits: not
  documented in the pages read; `/usage` attribution is the live reading.
- Whether a per-launch effort exists on the Agent tool in this client: the
  schema seen on 2026-11-14 offers one for explicitly requested cases only;
  the definition's `effort` field is the documented route.
- Agent teams and Workflow scripts: documented, not run for these measurements.
