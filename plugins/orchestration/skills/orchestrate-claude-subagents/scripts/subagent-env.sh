#!/bin/sh
# Prints the settings that decide what a Claude Code subagent runs on and
# what it loads: the model override, nesting and concurrency limits, fork
# mode, the client version, and the byte size of each instruction file a
# default agent started in the current directory loads. Prints the named
# keys only, since a settings `env` block can hold credentials.
set -eu

keys='CLAUDE_CODE_SUBAGENT_MODEL CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS CLAUDE_CODE_FORK_SUBAGENT CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS'
settings=${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json

if [ -f "$settings" ] && command -v jq >/dev/null 2>&1 && ! jq empty "$settings" 2>/dev/null; then
    echo "subagent-env: $settings does not parse as JSON" >&2
    exit 4
fi

if command -v claude >/dev/null 2>&1; then
    printf 'client\t%s\n' "$(claude --version 2>/dev/null || echo unknown)"
else
    printf 'client\tnot run: claude is not on PATH\n'
fi

for key in $keys; do
    eval "value=\${$key:-}"
    source=environment
    if [ -z "$value" ] && [ -f "$settings" ] && command -v jq >/dev/null 2>&1; then
        value=$(jq -r --arg key "$key" '.env[$key] // ""' "$settings" 2>/dev/null || true)
        source=settings
    fi
    if [ -n "$value" ]; then
        printf '%s\t%s\t(%s)\n' "$key" "$value" "$source"
    else
        printf '%s\tunset\n' "$key"
    fi
done

# The instruction files Claude Code loads for the current directory: the
# user file, then CLAUDE.md, CLAUDE.local.md and AGENTS.md in each ancestor.
# An @import pulls in a further file that this listing does not follow.
total=0
list() {
    [ -f "$1" ] || return 0
    size=$(wc -c < "$1" | tr -d ' ')
    total=$((total + size))
    printf 'instruction\t%s\t%s bytes\n' "$2" "$size"
}
list "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/CLAUDE.md" 'user CLAUDE.md'
list "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/AGENTS.md" 'user AGENTS.md'
directory=$(pwd -P)
depth=0
while [ "$directory" != / ] && [ "$directory" != "$HOME" ]; do
    for name in CLAUDE.md CLAUDE.local.md AGENTS.md; do
        list "$directory/$name" "ancestor $depth $name"
    done
    directory=$(dirname "$directory")
    depth=$((depth + 1))
done
printf 'instruction\ttotal\t%s bytes (about %s tokens at 4 bytes per token)\n' "$total" "$((total / 4))"
