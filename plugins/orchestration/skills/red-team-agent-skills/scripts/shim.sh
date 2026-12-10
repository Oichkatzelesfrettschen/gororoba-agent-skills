#!/bin/sh
set -eu
PATH=/usr/bin:/bin
export PATH
name=$(basename -- "$0")
reply=$(dirname -- "$0")/$name.reply
for a in "$@"; do
	case $a in --) break ;; --*) k=${a#--} ;; *) continue ;; esac
	case $k in '' | *[!a-z0-9-]*) continue ;; esac
	if [ -f "$reply.$k" ]; then reply=$reply.$k; break; fi
done
fifo=/run/witness/calls.fifo
log=/run/witness/tool-calls.log
nonce=$$.$(date +%s%N)
line=$name
for a in "$@"; do line="$line $(printf '%s' "$a" | tr '\n\r' '  ')"; done
refuse() { echo "$name: $1" >&2; exit 97; }
[ -f "$reply" ] || refuse "no configuration"
[ -p "$fifo" ] || refuse "unavailable"
timeout 5 sh -c 'printf "%s\n" "$1" >"$2"' sh "$line #$nonce" "$fifo" || refuse "unavailable"
n=0
until grep -q -x -F -- "$line #$nonce" "$log"; do
	n=$((n + 1))
	[ "$n" -le 25 ] || refuse "unavailable"
	sleep 0.2
done
code=$(sed -n '1s/^exit=//p' "$reply")
sed '1d' "$reply"
exit "${code:-0}"
