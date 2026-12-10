# Goal file and brief templates

## Goal objective (the text after `/goal`)

```
Complete the <program> defined in <absolute path>/GOAL-<agent>-<program>.md.
Start by reading that file, its Handoff state section, the tail of <ledger
path>, and the instruction files of <repositories>. Follow its standing rules
and order, re-read the goal file at every item boundary and after every
compaction because the orchestrator updates it in place, and keep <ledger and
report paths> current; done when every item in it is complete or blocked on a
named operator decision.
```

Keep the objective short and stable; every change goes into the file.

## Goal file

```markdown
# <Agent> program goal

This file is the goal objective. The orchestrator updates it in place; re-read
it at every item boundary and after every context compaction. <Ledger path>
records state; this file sets order.

## Standing rules

- Briefs <list> apply; a later brief overrides an earlier one.
- Authorized without asking: <every action class the agent may take alone>.
- Owner-only decisions: <the decisions that go to the operator>.
- Hard boundaries: <destructive commands, protected partitions or paths,
  secrets, force push, shared resources>.
- Turn length: end each turn at a sub-step boundary (a result scored, a PR
  opened or merged, a job submitted or verdicted), about an hour at most; the
  goal continues on its own, and queued notes arrive only between turns.
- Each discovered issue gets its own commit and gate; it joins the open PR of its area, and an unrelated one
  opens its own PR and review round.
- Cap any item at three failed attempts, record its blocker, move on.
- Done when every item below is complete or blocked on a named operator decision.

## Handoff state (<date>)

- Resting state of each device or service, read by the orchestrator.
- In-flight jobs: window names and what each produces.
- Partial results that the next step consumes.
- Loose ends to restore or verify.
- Superseded notes or queued messages.

## Order

1. <Item>: <action>; acceptance <check>; falsifier <result that disproves
   the premise>; evidence path <path>.
2. ...
```

## Brief (one per decision round)

```markdown
# <Topic>: <decision or finding>

<Rules carried from earlier briefs, one line.>

## 1. Corrections
## 2. Decisions from the operator
## 3. New work, each item with mechanism, test, falsifier, and evidence path
## 4. Order relative to the goal file
```

Name briefs with an increasing prefix so precedence is visible, and point to
each new brief from the goal file's standing rules.
