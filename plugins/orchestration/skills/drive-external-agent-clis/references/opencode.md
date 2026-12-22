# opencode as a reader

Help text of opencode v2.4.2; read `opencode run --help` after an upgrade.

- **Launch.** Run the binary itself, past any launcher script that rewrites its configuration, on a private
  server so the shared background service keeps its own servers:
  `opencode run --standalone --title reader --format json -m PROVIDER/MODEL "$(cat BRIEF)" </dev/null >STREAM.jsonl 2>STREAM.err`
  (without `--title`, opencode 2.6.4 sends the whole brief once more to generate a session title, and the stream omits
  that request and its tokens),
  then join the text of every `text` event of the stream, in order and separated by blank lines, as the report: findings can sit in text between
  tool calls, so the final text alone can drop some. A stream with a line that is not a JSON object is a failed attempt.
- **Configuration copy.** Copy the configuration directory, remove the `mcp` block from both `opencode.json` and
  `opencode.jsonc`, and link every other entry (skills included) to the original. Name the copy `opencode/` inside a
  fresh directory, point `XDG_CONFIG_HOME` at that directory (an absolute path, since a relative one can fall back
  to `~/.config`) and `OPENCODE_CONFIG` at `$XDG_CONFIG_HOME/opencode/opencode.json`. Set
  `OPENCODE_DISABLE_PROJECT_CONFIG=1`, so the reviewed repository's own `opencode.json` stays unread, and unset
  `OPENCODE_CONFIG_CONTENT`, `OPENCODE_CONFIG_DIR` and `OPENCODE_CLI_CONFIG_CONTENT`, so no inherited override
  restores a server or a permission. Setting `OPENCODE_CONFIG_CONTENT` with `enabled: false` leaves the servers
  running, so the copy is the switch.
- **Read-only permissions.** The copy carries a `permission` block that denies every tool it does not name (edit,
  write, command execution and pseudo-terminals, subagents, external directories, web fetch and search), allows the
  read tools, and lets `bash` run only exact commands such as `git status` and `git diff origin/main...HEAD`. A
  glob pattern also admits `--output=FILE`, `rg --pre` and a chained command, so list exact commands. Remove the
  top-level `permissions` and `tools` keys and every agent's `permission`, `permissions` and `tools` under `agent`
  and `agents`, and replace the top-level `permission` with the read-only block, so it is the only one in force.
- **Model order and spend.** Try models in a fixed order and stop at the first that returns a report. Record each
  attempt's verdict and reason, so the review record can cite it. A model fails on a nonzero exit, a top-level
  `error` event, a stream line that is not JSON or an empty report; an `Error:` line in tool output is report
  content. Read the provider's allowance before each paid model and start it only under the installation's ceiling,
  recording a spent or unreadable allowance as that model's failure. A brief of a private repository names no free
  model, since a free model can train on requests. Where the installation states its own ceiling, model order or
  eligibility rules, those govern.
- **Effort.** A model whose card defaults to its highest reasoning mode (GLM-5.3 defaults to max) spends the most
  when the run names none; name the variant (`-m provider/model#variant`).
