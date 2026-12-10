#!/bin/sh
# Sums the API usage each subagent of one Claude Code session recorded in its
# transcript. A transcript line with a requestId carries the usage of one
# request, repeated on every content block of that request, so the sum keeps
# one line per requestId. Prints one row per agent and a total; reads no
# message text.
#
# The list_usd column prices each request at the Anthropic first-party list
# rates below (US dollars per million tokens: input, output, cache read),
# with a 5-minute cache write at 1.25 times input and a 1-hour write at 2
# times. The table is dated 2026-11-03; a model outside it prices as 0 and
# its row ends in "unpriced". Haiku 5.5 is priced on its card for prompts of
# at most 100,000 tokens. A subscription plan meters usage differently, so
# the column ranks agents and is no bill.
#
# A transcript that jq cannot parse stops the run with exit 4 and no total.
#
# usage: subagent-usage.sh SESSION_DIR
#   SESSION_DIR is ~/.claude/projects/<project-key>/<session-id>; its
#   subagents/ directory holds agent-<id>.jsonl and agent-<id>.meta.json.
set -eu

if [ "$#" -ne 1 ] || [ ! -d "$1/subagents" ]; then
    echo "usage: subagent-usage.sh SESSION_DIR (a directory that holds subagents/)" >&2
    exit 2
fi
command -v jq >/dev/null 2>&1 || { echo "not run: jq is missing (package jq)" >&2; exit 3; }

case $1 in -*) dir=./$1 ;; *) dir=$1 ;; esac
rows=$(mktemp)
trap 'rm -f -- "$rows"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

prices='{
  "claude-fable-5-2":  [8, 40, 0.20],
  "claude-mythos-5-2": [8, 40, 0.20],
  "claude-opus-5-5":   [4, 20, 0.20],
  "claude-sonnet-5-5": [2, 10, 0.10],
  "claude-haiku-5-5":  [0.10, 0.50, 0.01]
}'

printf 'agent\tmodel\trequests\tfresh_in\twrite_5m\twrite_1h\tcache_read\toutput\tlist_usd\tdescription\n'
for transcript in "$dir"/subagents/agent-*.jsonl; do
    [ -f "$transcript" ] || continue
    id=$(basename "$transcript" .jsonl)
    meta=${transcript%.jsonl}.meta.json
    description=$(jq -r '.description // .agentType // ""' "$meta" 2>/dev/null || true)
    jq -rs --arg id "${id#agent-}" --arg description "$description" --argjson prices "$prices" '
        [ .[] | select(.requestId != null and .message.usage != null) ]
        | group_by(.requestId) | map(.[-1])
        | map(.message.usage as $u | {
            model: .message.model,
            fresh: ($u.input_tokens // 0),
            w1h: ($u.cache_creation.ephemeral_1h_input_tokens // 0),
            w5m: (($u.cache_creation_input_tokens // 0) - ($u.cache_creation.ephemeral_1h_input_tokens // 0)),
            read: ($u.cache_read_input_tokens // 0),
            output: ($u.output_tokens // 0) })
        | if length == 0 then empty else
          [ $id, (map(.model) | unique | join("+")), length,
            (map(.fresh) | add), (map(.w5m) | add), (map(.w1h) | add),
            (map(.read) | add), (map(.output) | add),
            (map(($prices[.model] // [0, 0, 0]) as $p
                 | (.fresh * $p[0] + .w5m * 1.25 * $p[0] + .w1h * 2 * $p[0]
                    + .read * $p[2] + .output * $p[1]) / 1000000) | add
             | . * 100 | round / 100),
            ($description + (if any(.[]; $prices[.model] == null) then " (unpriced)" else "" end)) ]
          | @tsv end' "$transcript" >>"$rows" || {
        echo "subagent-usage: $transcript does not parse; no total printed" >&2
        exit 4
    }
done
awk -F '\t' '
    { print; requests += $3; fresh += $4; w5 += $5; w1 += $6; read += $7; output += $8; usd += $9 }
    END { printf "total\t\t%d\t%d\t%d\t%d\t%d\t%d\t%.2f\t\n", requests, fresh, w5, w1, read, output, usd }' "$rows"
