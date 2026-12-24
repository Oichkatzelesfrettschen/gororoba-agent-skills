# grok as a reader

Help text of grok 1.0.89; read `grok --help` after an upgrade.

- **Launch.** Run it headless on the brief file and let the shell write the report:
  `grok --cwd WORKTREE --prompt-file BRIEF --no-leader --no-subagents --deny 'mcp__*' --deny 'Bash(git push*)'
  --deny 'Bash(gh *)' --deny 'Read(~/.ssh/**)' --deny 'Read(~/.config/**)' --output-format plain </dev/null >REPORT 2>REPORT.err`.
  A run that may outlast the turn goes in a named tmux session with the same command, the redirection inside it,
  so the report survives the session: `tmux new-session -d -s NAME 'grok ... >REPORT 2>REPORT.err'`. The codex
  program of section 6 does not apply to grok.
- **Working directory.** WORKTREE is a git worktree of the reviewed commit (`git worktree add --detach`), so the reader
  has history, the files and the tests. Pass no `--sandbox` and unset `GROK_SANDBOX`: a confined reader cannot load the
  host's interpreter and libraries. Name the path of the instruction file it reads first in the brief, since grok loads
  none above its working directory, and that directory bounds nothing it reads.
- **MCP servers.** `--deny "mcp__*"` refuses every MCP call while the servers still start. Skills load from the
  `[skills] paths` of `~/.grok/config.toml`.
- **Writes.** The brief tells it to edit no tracked file. `git status --short` before and after the run shows a change to
  a tracked or untracked file; a write to an ignored path needs a before-and-after listing of that path. The deny rules
  and the brief keep credential files out; they contain nothing.
- **Model and effort.** `-m MODEL` names the model and `--reasoning-effort EFFORT` (alias `--effort`) its effort;
  `grok-4.7` takes low, medium, high or xhigh and defaults to high (xAI model page), so name the effort the review
  needs.
