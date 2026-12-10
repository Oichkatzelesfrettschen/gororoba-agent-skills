---
name: run-and-watch-long-jobs
description: Start and watch work that runs longer than one turn - builds, backups, copies, scans, downloads, QPU jobs, CI runs and PR reviews. Covers the Monitor watch with fail-fast events and completion on the job's terminal marker, the fallback one-shot POSIX sh poll loop with deadline, failure cap and exit codes, GitHub polling through REST, and named tmux sessions with saved logs and status for jobs that outlive the session or the connection. Use when a command will outlast the turn or the session, or a remote job, CI run or review must be watched.
---

# Run and watch long jobs

The job's lifetime picks the mechanism. A job that ends inside the session gets
a watcher (the harness's monitor tool, or the job's own MCP wait tool). A job
that must outlive the session, the terminal or the connection runs in tmux, and
its log is the record a later session reads.

## Jobs that outlive the session: tmux

The two helper scripts need `tmux` and `bash`.

Start the job in a named session (the script creates the session or adds a
window) and read status from the saved logs:

```sh
scripts/run_in_tmux.sh --session archive_rsync --cwd ~/Downloads \
  --command "rsync -a --info=progress2 ..."
scripts/tmux_status.sh                         # the session list
scripts/tmux_status.sh --session archive_rsync
```

Detaching (`Ctrl-b d`) or closing the terminal leaves the job running. Logs
default to `~/logs/tmux_<session>_<timestamp>.log`. Keep the log after the job
ends; close the window once its result is captured.

## One-shot wait without Monitor: the poll loop

The loop stops on the first failed part, as the Monitor watch does.

- Run one background POSIX `sh` loop under `set -eu` that exits by itself, so
  the shell holds a few MB between polls instead of a loaded SDK for hours.
- Run each poll as a fresh process under `timeout -k 10 SECONDS`, so a hung
  network call dies with its poll.
- Run the poll and the `sleep` as background children and `wait` on them, with
  `trap cleanup EXIT` killing the recorded child and `trap 'exit 130' INT TERM
  HUP`; a signal reaches the waiting shell only between foreground commands.
- Give the loop an overall deadline, a cap on consecutive poll failures, a
  distinct exit code per ending (final, deadline, failures) and a log file;
  print only the final lines, so the completion notice carries the result.
- Test once at deadline 0 and once under `timeout -s TERM`, then list leftover
  processes with `ps -eo pid,args` before trusting the loop.

## Proving a detached job

Prove a detached job by its log content. `pgrep -f PATTERN` matches the shell
that carries the pattern, locally and over ssh; match the executable with
`pgrep -x`.

Poll GitHub through REST with `gh api`: `gh pr merge`, `gh pr create`, `gh pr
checks` and `gh run watch` spend the GraphQL bucket, which fifteen PRs of
polling exhaust for an hour.

## Tools

`references/tool-inventory.md` lists the session-persistence and
remote-transport packages this skill draws on: terminal multiplexers, resilient
shells, shared sessions, and file synchronization for moving results off a
machine that may go down.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
