#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
tmux_status.sh [--session NAME] [--lines N]

Shows tmux sessions and optionally captures the last N lines from the active pane
of each window in the given session.
EOF
}

SESSION=""
LINES="20"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --session) SESSION="${2:-}"; shift 2;;
    --lines) LINES="${2:-}"; shift 2;;
    -h|--help) usage; exit 0;;
    *) echo "unknown arg: $1" >&2; usage; exit 2;;
  esac
done

if ! tmux ls >/dev/null 2>&1; then
  echo "no tmux server running"
  exit 0
fi

echo "sessions:"
tmux ls

if [[ -z "$SESSION" ]]; then
  exit 0
fi

if ! tmux has-session -t "=$SESSION" >/dev/null 2>&1; then
  echo "missing session: $SESSION"
  exit 1
fi

echo
echo "windows for $SESSION:"
tmux list-windows -t "=$SESSION" -F '#{window_index}:#{window_name} active=#{window_active} panes=#{window_panes}'

echo
echo "tail (last $LINES lines) per pane:"
while IFS= read -r pane_id; do
  echo
  echo "== $pane_id =="
  tmux capture-pane -p -t "$pane_id" -S "-$LINES" | sed -r 's/\x1b\[[0-9;]*m//g' |
    awk 'NF { last = NR } { buf[NR] = $0 } END { for (i = 1; i <= last; i++) print buf[i] }' | tail -n "$LINES" || true
done < <(tmux list-panes -s -t "$SESSION" -F '#{session_name}:#{window_index}.#{pane_index}' )
