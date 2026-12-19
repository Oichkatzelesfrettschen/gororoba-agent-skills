# The advisor tool, decomposed

Sources: `https://code.claude.com/docs/en/advisor.md` (sha256
1b51ace9ba17a6a00ab396f52dac5d51b924b24b4d06b071a7c26ece17b1f5bf as fetched 2026-12-19) and
`https://platform.claude.com/docs/en/agents-and-tools/tool-use/advisor-tool.md` (sha256
0f06ffcf5245329c56e74930f80c48279f504e2c3e9695c6061a3836195ec429, same day), marked *documented*; one Claude Code session transcript of 2026-12-19, marked *measured*; and statements about
what neither shows, marked *hypothesis*. The advisor's own system prompt is not published, so nothing here quotes it.

## Turn-off

*Documented.* The advisor in Claude Code is deprecated. It turns off on 2027-01-05 UTC for Claude subscriptions and
Console accounts, and on 2027-01-20 UTC for Enterprise organizations billed through AWS Marketplace and for Claude
Platform on AWS and Claude Models on Google Cloud. From Claude Code v2.1.353, the environment variable
`CLAUDE_CODE_ENABLE_DEPRECATED_ADVISOR=1` keeps it after that date; the page gives the variable no end date. The
stated replacement is one strong main model.

## Property by property

| Property | Advisor tool | Counsel |
|---|---|---|
| Who decides to consult | *Documented.* The executor model; the call carries an empty input. Timing is model-driven, steered by the tool description | The agent, at the five moments of SKILL.md section 1; an instruction file can make a moment mandatory |
| When | *Documented.* Early, after a few exploratory reads; at the end, after writes and test output; when stuck; before a change of approach. The deliverable is made durable before the closing call | The same four, named `plan`, `done`, `stuck`, `pivot`, with the same durable-first rule; `verdict` adds the last-reviewer use |
| What the reader receives | *Documented.* The whole transcript: system prompt, tool definitions, earlier turns, tool results, and the executor's text so far | The packet: turns, tool calls and the text of results, numbered; no system prompt, tool definition, thinking, image, document or subagent transcript; `--attach` adds named files. A fork receives the conversation itself |
| How it reaches the reader | *Documented.* Server-side, inside one API request, as quoted context | A file, carried by a route the agent chooses; redacted first, since it may leave the machine |
| The reader's own setup | *Documented.* An Anthropic system prompt, no tools, no context management. A transcript over the reader's window fails with `prompt_too_long` | The role block at the head of the packet, readable by anyone; a byte budget that clips long output and then drops old entries, and reports both in the manifest; a seat with tools can open the files a claim names |
| What comes back | *Documented.* Advice text only; the reader's thinking is withheld. Newer advisor models return it encrypted (`advisor_redacted_result`), readable by the executor and not by the operator. *Measured.* The transcript of 2026-12-19 stores that variant | A plain report on disk in a fixed form: a first-line verdict, numbered points with entry numbers, or one ruling per finding |
| Reader's model | *Documented.* At or above the executor in a published ranking; the same model is accepted | Any seat. A weaker seat is recorded as a second reader. A different family is available, which the advisor tool never offered |
| Cost | *Documented.* A separate inference at the advisor's rates; its read of the transcript is uncached by default, whole at every call. *Measured.* One call late in a session read 113,422 input tokens, none from cache, and wrote 5,131 output tokens | Bounded by `--max-bytes`; a free seat spends quota, a Claude seat spends the account's budget and follows its rules |
| Failure | *Documented.* An error result (`overloaded`, `too_many_requests`, `prompt_too_long`, `execution_time_exceeded`, `max_uses_exceeded`, `model_not_found`, `unavailable`); the executor continues without advice | An exit status of the builder or the seat, and a wall-clock limit the agent sets at launch in place of `execution_time_exceeded`; the next seat takes the packet; the record says `not run` with the reason |
| How the executor treats advice | *Documented.* Serious weight; a step that fails on trial or a primary source that contradicts a claim overrides it; a passing self-test does not; a conflict goes back in one more call | The same rules, in SKILL.md section 4, plus one the encrypted advice made impossible: the operator can read the report |
| Injection surface | *Hypothesis.* The transcript is quoted to the advisor; how its prompt marks it is not published | The session sits between markers that carry a digest of its bytes, under a statement that it is data; the answer is data in turn |
| Independence | *Inference from the pairing table.* Same vendor, usually the same family, so executor and advisor can share an error | Seats of other families exist, and two agreeing readers of one family count once |

## What does not carry over

- **One request, no setup.** The advisor needed no file and no route. A consult takes a build step and a launch, so
  the agent has to decide to do it; the moments table exists to make that decision routine.
- **The exact transcript.** Only a fork receives the system prompt and tool definitions. A packet reader judges
  from actions and results, which is where claims of success are checked. It cannot hold the agent to an
  instruction it never sees, so a consult about compliance attaches the instruction file.
- **Non-text content.** The advisor's transcript carried image and document blocks. The packet carries a marker in
  their place, and a consult that turns on a screenshot attaches a description of it.
- **The text in progress.** The advisor saw the executor's text so far in the turn. A packet is built from rows
  already on disk, so a draft answer reaches the counsel only as an attachment or inside the question.
- **Advice that stays in view.** The advisor's result became part of the transcript. A counsel's report is a file;
  the agent quotes what it acts on into the session.
- **A server-side cap.** `max_uses` bounded the advisor per turn. A counsel is bounded by the rule of SKILL.md
  section 1 and by the seat's own quota.
- **A reader inside the turn.** The advisor answered within the executor's own request, on the conversation as it
  stood. A packet is a snapshot the agent builds and waits on: the session can move on before the answer returns,
  and the build and the reading cost the agent context the server-side transfer never charged. A consult therefore
  sits at a pause (the five moments), and advice is checked against the entries written since the packet.
- **The request after a compaction.** *Hypothesis.* The advisor read the request the executor sent, which after a
  compaction holds a summary in place of the earlier turns. The builder reads the transcript file from its first
  row, so a packet can hold turns the executor no longer sees, with the summary as one more user entry.
  *Measured, 2026-12-19:* one transcript held a single summary row of type `user` beside its full earlier rows.
- **The advisor's prompt.** Its wording is unknown, so the role block is a reconstruction from the documented
  behavior, and calibration on the fixtures is what stands behind it.

## What the counsel adds

- Readable, storable answers with entry numbers, so a ruling can be checked and a record can cite it.
- A reader that can open files, on the seats that have tools.
- A choice of family and of effort per consult, and a panel for the changes that warrant one.
- A check that every finding received exactly one ruling with evidence.
- A known-bad and known-good pair that a seat passes before it is trusted.
