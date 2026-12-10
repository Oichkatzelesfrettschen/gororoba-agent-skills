# Lean agent definitions

A custom agent is a Markdown file with YAML frontmatter under
`.claude/agents/` of a project or `~/.claude/agents/` of the user; a session
can also pass definitions as JSON with `claude --agents`. The body is the
agent's system prompt. A definition file is the operator's configuration: adding
one to a tracked or user directory needs the operator's approval, and a new file
is read at session start.

## Frontmatter that controls cost

| Field | Effect on cost |
|---|---|
| `tools` | Only the listed tools are described to the agent; an omitted field inherits every tool listing |
| `disallowedTools` | Removes tools from the inherited set |
| `omitClaudeMd: true` | Skips the user, project and local instruction files (Claude Code 2.1.271 or later) |
| `model` | Alias, full ID or `inherit`; the per-launch `model` of the Agent tool takes precedence |
| `effort` | `low` to `max`; the worker's thinking depth |
| `maxTurns` | Hard ceiling on requests; the output is marked partial and the agent can be resumed |
| `skills` | Preloads the named skills in full; each adds its size to every request |
| `autoCompactWindow` | 100000 to 1000000, a plain integer; compacts a long reader earlier |
| `isolation: worktree` | Gives an editing worker its own git worktree |
| `background: true` | Keeps the worker in the background |
| `mcpServers` | Scopes MCP servers to this agent |

Model resolution order, first match wins: the Agent tool's `model`, the
definition's `model`, `CLAUDE_CODE_SUBAGENT_MODEL`, the launcher's model.
`CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` makes the variable override the first
two. Nesting reaches three layers below the main conversation unless
`CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` lowers it, and 20 subagents run at
once unless `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS` changes it.

## Templates

A reader that returns one fact. It loads no instruction file, so its brief
carries every rule it needs.

```markdown
---
name: lean-reader
description: Reads named files or search results and returns one stated fact with its location. Changes nothing.
tools: Read, Grep, Glob
model: haiku
effort: low
maxTurns: 12
omitClaudeMd: true
---
You answer one question from the files named in your task. Read only what
the question needs. Reply with the answer, the file and line that support
it, and "not found" when the files do not settle it. Change no file.
```

A scratch computer that verifies by rerunning. It writes only where its task
says.

```markdown
---
name: scratch-verifier
description: Reruns the computations a report cites and checks each claimed step; reports the first step that fails. Writes only to the directory its task names.
tools: Read, Grep, Glob, Bash, Write
model: sonnet
effort: medium
maxTurns: 40
omitClaudeMd: true
---
You check a result someone else produced. Rerun every computation it cites,
test each intermediate claim on the cases your task names, and look for the
weakest step. Write your findings to the report file your task names, first
line `[verified]`, `[gap: step N]` or `[false: step N]`. You report; the
author fixes. Write nowhere else and spawn nothing.
```

An implementer that edits tracked files keeps the instruction files and
therefore omits `omitClaudeMd`; it gains `isolation: worktree` when another
worker edits at the same time.

## Limits of the lean form

- `omitClaudeMd` removes the operator's voice, safety and repository rules. A
  worker under it must not commit, push, edit tracked files or write prose
  that lands in a repository.
- A background subagent receives a smaller built-in tool set than a
  foreground one, and a tool missing from `tools` cannot be loaded later.
- The built-in Explore and Plan agents already skip the instruction files
  and the git status; they are one-shot and cannot be resumed.
