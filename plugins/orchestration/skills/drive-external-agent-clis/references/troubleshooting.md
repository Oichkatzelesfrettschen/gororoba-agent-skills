# Failure signatures

| Signature | Cause | Fix |
|---|---|---|
| Text sits in the composer after Enter on an idle session | the paste burst absorbed the Enter | send one more Enter; confirm "esc to interrupt" |
| "tab to queue message" in the footer | the session is working | send Tab; confirm the queued entry |
| A multi-line paste vanishes | paste into a working session | write the text to a file and send its path in one line |
| Agent stalls with "Pursuing goal" and no progress | a question waits under the queue panel | run `codex-pane-state.sh`; open with Alt+Up and answer |
| "Goal stalled" right after the agent asked a question | the question vanished unanswered when its turn ended | send "Answer to <question>: <choice>"; the message restarts the goal |
| Footer reads "Goal stalled" or "Goal paused" for another reason | interrupt, crash, or auth refresh stall | `/goal resume`; when the stall repeats, hand off to a fresh session |
| `codex queue` notes never reach an agent pursuing a `/goal`; `queued_items` in `~/.codex/queue_1.sqlite` grows | the goal's auto-continue starts the next turn at once, so no between-turn gap delivers the queue (codex-cli 0.161.0: two turn boundaries passed with eight items pending) | put every instruction in the goal file and order a re-read at each sub-step boundary; list pending items with `sqlite3 -readonly ~/.codex/queue_1.sqlite "select queue_order, substr(payload_json,1,120) from queued_items where thread_id='ID'"`; expect the backlog to arrive together when the goal pauses |
| A steered note derailed the agent's current task | Enter in a working session steers instead of queueing | queue notes with Tab or `codex queue`; steer only on purpose |
| The tmux window vanished after Ctrl+C | Ctrl+C on an empty composer quits Codex | `codex resume THREAD_ID -m SLUG -c model_reasoning_effort=EFFORT --no-alt-screen`, Enter at "Resume paused goal?"; the conversation and goal survive |
| A command keeps running after Esc or handoff | interrupted commands continue as background terminals | `/ps` and `/stop` in the old session before `/quit` |
| Footer reads "Goal hit usage limits" | account quota | wait for the reset or switch to a cheaper slug with `/model`, then `/goal resume` |
| "not supported when using Codex with a ChatGPT account" | slug outside the account | choose another slug from `codex-models.sh`; tell the operator |
| Exec header shows a different model or effort than requested | config default won over a typo or missing `-c` | stop the run; relaunch with the exact slug and `-c model_reasoning_effort=` |
| Every new session runs on the priority tier | an earlier `/fast` wrote `service_tier` to `config.toml` | read `config.toml`; restore the operator's default value |
| Agent asks permission for routine steps | the goal file omits that authorization | answer from the operator's recorded authorization, or ask the operator; add the action class to the standing rules only on the operator's word |
| Agent follows an outdated instruction | a superseded queued note or brief | send the correction; edit or mark the brief superseded; drain stale queued notes at handoff |
| Agent repeats a failing approach | no retry cap or missing root cause | enforce the three-attempt cap; supply the mechanism or the falsifier as a brief |
| Sandbox run cannot reach adb, sockets, or tmux | `workspace-write` blocks them | run those steps from the orchestrator or launch an interactive session with the access the work needs |
| `pgrep -f PATTERN` finds the wrong process | the pattern matches the calling shell | match the executable with `pgrep -x` or read `/proc/PID/exe` |
| Goal objective in the database differs from the file | the objective changed without a file update, or the reverse | keep the objective a pointer to the file; verify with `codex-goals.sh THREAD_ID` |
