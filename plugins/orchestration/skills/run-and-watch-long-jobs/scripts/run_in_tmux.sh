#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
run_in_tmux.sh --session NAME --command CMD [--cwd DIR] [--log FILE] [--window NAME]

Starts CMD in tmux:
- if session exists: creates a new window
- else: creates a new detached session

Writes stdout/stderr to LOG (default: ~/logs/tmux_<session>_<timestamp>.log)
EOF
}

SESSION=""
CMD=""
CWD=""
LOG=""
WINDOW=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --session|--command|--cwd|--log|--window)
      if [[ $# -lt 2 ]]; then
        echo "missing value for $1" >&2
        usage
        exit 2
      fi
      case "$1" in
        --session) SESSION="$2";;
        --command) CMD="$2";;
        --cwd) CWD="$2";;
        --log) LOG="$2";;
        --window) WINDOW="$2";;
      esac
      shift 2;;
    -h|--help) usage; exit 0;;
    *) echo "unknown arg: $1" >&2; usage; exit 2;;
  esac
done

if [[ -z "$SESSION" || -z "$CMD" ]]; then
  usage
  exit 2
fi

if [[ -z "$CWD" ]]; then
  CWD="$(pwd)"
fi

TS="$(date +%Y%m%d_%H%M%S)"
if [[ -z "$LOG" ]]; then
  mkdir -p "$HOME/logs"
  LOG="$HOME/logs/tmux_${SESSION}_${TS}.log"
fi

if [[ -z "$WINDOW" ]]; then
  WINDOW="${TS}"
fi

RUNNER="$(mktemp "${TMPDIR:-/tmp}/tmuxjob.XXXXXX")"
chmod 700 "$RUNNER"

# Each value enters the runner as one %q word, so a path with spaces survives; the command's exit status is
# captured where set -e cannot end the runner first, and every line reaches the log.
{
  printf '#!/usr/bin/env bash\nset -uo pipefail\n'
  printf 'trap %q EXIT\n' "rm -f -- $(printf '%q' "$RUNNER")"
  printf 'trap %q INT\ntrap %q TERM\n' 'exit 130' 'exit 143'
  printf 'cd -- %q || exit 1\n' "$CWD"
  printf '{\n'
  printf '  echo "start=$(date -Is)"\n'
  printf '  echo "cwd=$(pwd)"\n'
  printf '  printf %q %q\n' 'cmd=%s\n' "$CMD"
  printf '  rc=0\n'
  printf '  bash -lc %q || rc=$?\n' "$CMD"
  printf '  echo "exit=$rc"\n'
  printf '  echo "done=$(date -Is)"\n'
  printf '} 2>&1 | tee -a -- %q\n' "$LOG"
} >"$RUNNER"

# The runner goes to tmux as two words, which tmux executes without a shell, so a TMPDIR with a space survives.
tmux start-server || { rm -f -- "$RUNNER"; exit 1; }

# =NAME matches the session exactly; a bare name would also match a session it is a prefix of.
if tmux has-session -t "=$SESSION" 2>/dev/null; then
  tmux new-window -t "=$SESSION:" -n "$WINDOW" -c "$CWD" bash "$RUNNER" || { rm -f -- "$RUNNER"; exit 1; }
else
  tmux new-session -d -s "$SESSION" -n "$WINDOW" -c "$CWD" bash "$RUNNER" || { rm -f -- "$RUNNER"; exit 1; }
fi

echo "started tmux session: $SESSION (window: $WINDOW)"
echo "attach: tmux attach -t $SESSION"
echo "log: $LOG"
