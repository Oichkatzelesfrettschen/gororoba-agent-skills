# grok as a reader

Help text of grok 1.0.89; read `grok --help` after an upgrade.

- **Launch.** Run it headless on the brief file and let the shell write the report:
  `grok --cwd DIR --prompt-file BRIEF --deny "mcp__*" --no-subagents --output-format plain </dev/null >REPORT 2>REPORT.err`.
  A run that may outlast the turn goes in a named tmux session with the same command, the redirection inside it,
  so the report survives the session: `tmux new-session -d -s NAME 'grok ... >REPORT 2>REPORT.err'`. The codex
  program of section 6 does not apply to grok.
- **Working directory.** grok reads only inside its working directory and the folders `--add-dir` names. Put every
  file under review there, and name the path of the instruction file it should read first in the brief, since it
  reads none above that directory.
- **MCP servers.** `--deny "mcp__*"` refuses every MCP call while the servers still start. Skills load from the
  `[skills] paths` of `~/.grok/config.toml`.
- **Writes.** The brief tells it to change no file. `git status --short` before and after the run shows a change to
  a tracked or untracked file; a write to an ignored path needs a before-and-after listing of that path; `--sandbox PROFILE` limits file and network access where the installation defines a profile.
- **Model and effort.** `-m MODEL` names the model and `--reasoning-effort EFFORT` (alias `--effort`) its effort;
  `grok-4.7` takes low, medium, high or xhigh and defaults to high (xAI model page), so name the effort the review
  needs.
