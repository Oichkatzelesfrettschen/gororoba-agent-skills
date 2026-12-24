#!/bin/sh
# Deliver one single-line message to an interactive Codex TUI in tmux and
# confirm delivery.
# Usage: codex-send.sh [--steer] TMUX_TARGET 'message text'
#
# Idle session: the text is submitted as a new turn.
# Working session, default: the text is queued with Tab and runs as the next
#   turn; the current turn finishes untouched.
# Working session, --steer: the text is sent with Enter and injected into the
#   current turn after its next tool call, where it can replace the turn's
#   pending instruction.
# Exit 0 on confirmed delivery, 1 when delivery is not confirmed.
set -eu

STEER=0
if [ "${1:-}" = "--steer" ]; then
	STEER=1
	shift
fi
[ $# -eq 2 ] || {
	echo "usage: $0 [--steer] TMUX_TARGET 'single-line message'" >&2
	exit 2
}
TARGET=$1
MSG=$2
# tmux resolves a bare session name by prefix, so the exact form =SESSION: keeps a session such as codex-other
# from receiving the message; a pane target needs the colon. A window id (@N) or pane id (%N) is already exact.
case $TARGET in
=* | @* | %*) ;;
*) TARGET="=$TARGET" ;;
esac
case $TARGET in
*:* | @* | %*) ;;
*) TARGET="$TARGET:" ;;
esac

case $MSG in
*'
'*)
	echo "message must be one line; put long briefs in a file and send its path" >&2
	exit 2
	;;
esac

pane() { tmux capture-pane -p -t "$TARGET"; }
has() { pane | grep -q -- "$1"; }

# display-message exits 0 with empty output for a missing target, so the pane id it prints is the existence check.
pane_id=$(tmux display-message -p -t "$TARGET" "#{pane_id}" 2>/dev/null) || pane_id=
[ -n "$pane_id" ] || {
	echo "no tmux session for $TARGET" >&2
	exit 1
}
if has 'enter submit' || has 'enter select' || has 'shift+Left to answer'; then
	echo "pane shows a question or menu; answer it before sending" >&2
	exit 1
fi

if has 'esc to interrupt'; then
	tmux send-keys -t "$TARGET" -l -- "$MSG"
	sleep 1
	if [ "$STEER" -eq 1 ]; then
		tmux send-keys -t "$TARGET" Enter
		sleep 2
		if has 'Messages to be submitted after next tool call'; then
			echo "steered: injected into the current turn after its next tool call"
			exit 0
		fi
	else
		tmux send-keys -t "$TARGET" Tab
		sleep 2
		if has 'Queued follow-up inputs' || has 'edit last queued message'; then
			echo "queued: runs as the next turn"
			exit 0
		fi
	fi
	echo "delivery not confirmed; inspect the pane" >&2
	exit 1
fi

tmux send-keys -t "$TARGET" -l -- "$MSG"
sleep 1
tmux send-keys -t "$TARGET" Enter
sleep 2
if ! has 'esc to interrupt'; then
	# The first Enter after a paste burst can be absorbed.
	tmux send-keys -t "$TARGET" Enter
	sleep 3
fi
if has 'esc to interrupt'; then
	echo "submitted: new turn started"
	exit 0
fi
echo "delivery not confirmed; inspect the pane" >&2
exit 1
