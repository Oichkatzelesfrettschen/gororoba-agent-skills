# Board template

One file, append-only, numbered entries, written by the coordinating
context. Workers write reports, never the board.

```markdown
# Board: <run name> (<date>)

#1 scope: <the outcomes of this run, one line each, with their checks>
#2 prediction: spend <range, in the unit of subagent-usage.sh>; outcomes
   expected to land: <list>; parent-alone baseline: <estimate>
#3 stop rule: <every outcome has an exit | spend passes N | time T>
#4 assign <worker> (<model>, <agent definition>): <outcome>; brief <path>;
   budget <attempts or tool calls>; report <path>
#5 result #4: [done] <report path>
#6 judgment #5: accepted | returned for <gap> | taken over; check rerun:
   <command, result>; acceptance cost <calls>
#7 usage <worker>: requests, written, reread, output, list USD
#8 close: outcomes landed against #2; spend against #2; what each brief
   lacked; what conflicted; which layer earned its context
```

Rules:

- An entry is never edited; a correction is a new entry that cites the old
  number.
- An entry cites results by number and path and quotes at most one line.
- Entry #2 is written before the first launch, and the closing entry
  compares against it. The deviation is the finding.
- Cautions from an earlier run are not copied into a new board; the rules
  that still apply live in the briefs.
