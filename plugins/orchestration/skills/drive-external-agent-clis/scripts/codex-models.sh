#!/bin/sh
# Print the Codex models the signed-in account offers, from the CLI's own
# model cache. Usage: codex-models.sh [--all] [--json]
#   --all   include models the cache marks hidden
#   --json  print the raw selected entries instead of the table
set -eu

CACHE=${CODEX_HOME:-$HOME/.codex}/models_cache.json
SHOW_ALL=0
RAW=0
for arg in "$@"; do
	case $arg in
	--all) SHOW_ALL=1 ;;
	--json) RAW=1 ;;
	*)
		echo "usage: $0 [--all] [--json]" >&2
		exit 2
		;;
	esac
done

command -v jq >/dev/null 2>&1 || {
	echo "jq is required" >&2
	exit 1
}
[ -r "$CACHE" ] || {
	echo "no model cache at $CACHE; start any codex session once to fetch it" >&2
	exit 1
}

# shellcheck disable=SC2016 # $all is a jq variable, not a shell one.
FILTER='.models[] | select($all == 1 or .visibility == "list")'
if [ "$RAW" -eq 1 ]; then
	jq --argjson all "$SHOW_ALL" "[$FILTER]" "$CACHE"
	exit 0
fi

printf 'cache: %s  fetched_at: %s  client: %s\n' "$CACHE" \
	"$(jq -r '.fetched_at // "unknown"' "$CACHE")" \
	"$(jq -r '.client_version // "unknown"' "$CACHE")"
printf 'cli:   %s\n\n' "$(codex --version 2>/dev/null || echo 'codex not on PATH')"

jq -r --argjson all "$SHOW_ALL" "
  ($FILTER) |
  [ .slug,
    (.visibility // \"\"),
    (.default_reasoning_level // \"\"),
    ((.supported_reasoning_levels // []) | map(.effort) | join(\"/\")),
    ((.service_tiers // []) | map(.name + \" (\" + .description + \")\") | join(\"; \") | if . == \"\" then \"-\" else . end),
    ((.context_window // 0) | tostring),
    (.description // \"\")
  ] | @tsv" "$CACHE" |
	awk -F '\t' 'BEGIN {
		printf "%-26s %-5s %-7s %-34s %-36s %-8s %s\n", "SLUG", "VIS", "DEFAULT", "EFFORTS", "SPEED TIERS", "CONTEXT", "DESCRIPTION"
	}
	{
		printf "%-26s %-5s %-7s %-34s %-36s %-8s %s\n", $1, $2, $3, $4, $5, $6, $7
	}'

printf '\nconfig defaults (%s):\n' "${CODEX_HOME:-$HOME/.codex}/config.toml"
grep -E '^(model|model_reasoning_effort|plan_mode_reasoning_effort|service_tier|approval_policy|sandbox_mode)[[:space:]]*=' \
	"${CODEX_HOME:-$HOME/.codex}/config.toml" 2>/dev/null || echo '  (none set)'
