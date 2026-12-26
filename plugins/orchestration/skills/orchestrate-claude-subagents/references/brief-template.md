# Brief template

Write the brief to a file in the repository's ignored local directory and
launch the worker with one sentence that names the file. Fill every section;
delete none. Keep it under two pages: a worker rereads it on every request.

```markdown
# Brief: <outcome in six words>

You are <role: prover | implementer | verifier | reader> for one bounded
task. This file is all the context you get.

## Rules (the operator's, word for word)
- <each constraint and prohibition that applies, copied verbatim>
- Write only to <paths>. Change nothing else. Never commit, push or stash.
  <or, for an implementer: commit by path on branch X, push before the
  first long step when the operator's authorization covers that remote,
  never force-push>
- Spawn no subagents.
- These steps need no approval: <reading any file, running the named tests,
  rerunning a failed read-only command>.

## Outcome
<what must be true when you finish, as a check the launcher can run:
a command and its expected result, or a statement and the test of it>

## What you own and what you leave alone
<files or questions that are yours; files and questions that are another
worker's or the launcher's>

## What you need to know
<notation and settled decisions; the two or three files to read first, with
the function or section to look at; commands with their environment>
<the common-rules file of this run: how a fresh worktree becomes usable,
the ledgers and gates a new file must enter; each open policy choice, marked
decided (with the decision) or "decide and report">

## Exits (take exactly one)
Your hard ceiling is <T> requests; past it your output stops and is marked
partial. Keep at least two requests for the report and the reply. (Delete
these two lines when the definition sets no `maxTurns`.)
- `[done]`: <the outcome holds; evidence listed>
- `[counterexample]` or `[defect]`: <the outcome is false or blocked; the
  smallest case that shows it, with the script>
- `[stop]`: after <N distinct attempts | M requests>, what was tried,
  where each attempt broke, the strongest result established, and the next
  discriminating check.

## Report
Write <path> (a result file named for its content; the harness refuses a
subagent's write of a file it reads as a report). First line: the exit tag. Then findings with file and line,
commands run with results, anything that conflicts with this brief, and
what you did not check. Reply to the launcher in at most <150> words naming
the file.
```

Checks before launch:

- The outcome is a check, not an activity.
- A universal statement names its degenerate cases, and the worker tests
  them first.
- Every settled decision rests on a fact verified today, and each fact in the
  brief is marked verified or believed, so the worker knows which to test.
- "There is none" is written as the search that found none: its pattern and its
  scope.
- A list of files comes from the whole search output, counted, never from its
  first lines; the worker is told to report a member the list misses.
- No instruction addressed to the launcher (which skill to use, what to
  delegate) leaked into the brief.
- Two briefs that share an interface state the same decision about it.
- The model and, through the definition, the effort are named.
- T in the Exits section is the definition's `maxTurns`, and M is at most
  T minus 2.
