#!/bin/sh
# Read Codex thread goals from the CLI's goal database without writing to it.
# Usage: codex-goals.sh [THREAD_ID]
#   no argument: every goal, newest first, objective truncated
#   THREAD_ID:   that thread's full row
set -eu

DB=${CODEX_HOME:-$HOME/.codex}/goals_1.sqlite
command -v sqlite3 >/dev/null 2>&1 || {
	echo "sqlite3 is required" >&2
	exit 1
}
[ -r "$DB" ] || {
	echo "no goal database at $DB" >&2
	exit 1
}

if [ $# -eq 0 ]; then
	sqlite3 -readonly -header -column "$DB" "
	  SELECT thread_id, status,
	         printf('%.1f h', time_used_seconds / 3600.0) AS time_used,
	         tokens_used,
	         datetime(updated_at_ms / 1000, 'unixepoch', 'localtime') AS updated,
	         substr(replace(objective, char(10), ' '), 1, 90) AS objective
	  FROM thread_goals ORDER BY updated_at_ms DESC LIMIT 20;"
else
	case $1 in
	*[!0-9a-fA-F-]*)
		echo "thread id must be a UUID" >&2
		exit 2
		;;
	esac
	sqlite3 -readonly -line "$DB" "
	  SELECT thread_id, goal_id, status, token_budget, tokens_used,
	         time_used_seconds,
	         datetime(created_at_ms / 1000, 'unixepoch', 'localtime') AS created,
	         datetime(updated_at_ms / 1000, 'unixepoch', 'localtime') AS updated,
	         objective
	  FROM thread_goals WHERE thread_id = '$1';"
fi
