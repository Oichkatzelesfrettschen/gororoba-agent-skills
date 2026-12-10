#!/bin/sh
# Classify an interactive Codex TUI pane in tmux and print its recent activity.
# Usage: codex-pane-state.sh TMUX_TARGET [LINES]
# Prints one STATE line (QUESTION, MENU, WORKING, IDLE, or GONE), the goal,
# the goal state, and the last LINES non-blank lines (default 12).
set -eu

[ $# -ge 1 ] || {
	echo "usage: $0 TMUX_TARGET [LINES]" >&2
	exit 2
}
TARGET=$1
LINES=${2:-12}

if ! PANE=$(tmux capture-pane -p -t "$TARGET" 2>/dev/null); then
	echo "STATE: GONE (no tmux pane $TARGET)"
	exit 1
fi

has() { printf '%s\n' "$PANE" | grep -q -- "$1"; }

if has 'enter submit' || has 'to answer'; then
	STATE=QUESTION
elif has 'enter select'; then
	STATE=MENU
elif has 'esc to interrupt'; then
	STATE=WORKING
else
	STATE=IDLE
fi

QUEUED=no
has 'Queued follow-up inputs' && QUEUED=yes
COMPOSER_TAB=no
has 'tab to queue message' && COMPOSER_TAB=yes

FOOTER=$(printf '%s\n' "$PANE" | grep -v '^[[:space:]]*$' | tail -1)
GOAL=$(printf '%s\n' "$FOOTER" | grep -oE '(Pursuing goal|Goal paused|Goal stalled|Goal achieved|Goal hit usage limits)( \([^)]*\))?' | head -1 || true)

printf 'STATE: %s\n' "$STATE"
printf 'GOAL: %s\n' "${GOAL:-none shown}"
printf 'QUEUED: %s  UNSENT_TEXT_WAITING_FOR_TAB: %s\n' "$QUEUED" "$COMPOSER_TAB"
printf 'FOOTER: %s\n' "$(printf '%s' "$FOOTER" | tr -s ' ' | cut -c1-200)"
printf -- '--- last %s lines ---\n' "$LINES"
printf '%s\n' "$PANE" | grep -v '^[[:space:]]*$' | tail -n "$LINES" | cut -c1-220
