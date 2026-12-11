#!/bin/sh
# Checks of the published tree. The relative links of README.md name existing files. Under plugins/, outside test fixtures (a fixture carries a defect on purpose): each
# SKILL.md frontmatter name and description pass the quoting and comment checks of the frontmatter lint, and each relative Markdown link names an existing file
# (anchors, reference-style links, links inside fenced code and placeholder targets are outside the check). Over the whole tree: at least one skill is present, no
# file of one installation (local.md, outcomes.md, incidents.md under references/) is present, and no line holds an absolute home
# path under the home or Users root. The private facts of an installation are removed where the tree is
# generated; these checks guard the tree's shape and catch two leak shapes, and they are no privacy scan.
#
# Usage: sh ci/check.sh (from any directory). Exit 0 when every check passes, 1 otherwise.
set -eu

PYTHON=${PYTHON:-python3}
cd "$(dirname "$0")/.."
status=0

skills=$(find plugins -type f -name SKILL.md ! -path '*/fixtures/*' | wc -l)
if [ "$skills" -eq 0 ]; then
	echo 'no SKILL.md under plugins/' >&2
	exit 1
fi
find plugins -type f -name SKILL.md ! -path '*/fixtures/*' -exec "$PYTHON" -I ci/check_skill_frontmatter.py {} + ||
	status=1
find plugins -type f -name '*.md' ! -path '*/fixtures/*' -exec "$PYTHON" -I ci/check_skill_links.py {} + ||
	status=1
"$PYTHON" -I ci/check_skill_links.py README.md || status=1

locals=$(find . -path ./.git -prune -o \( -path '*/references/local.md' -o -path '*/references/outcomes.md' -o -path '*/references/incidents.md' \) -print)
if [ -n "$locals" ]; then
	printf '%s\n' "$locals" | sed 's/^/file of one installation: /' >&2
	status=1
fi

found=0
hits=$(grep -rnEI --exclude-dir=.git '/(home|Users)/[A-Za-z0-9._][A-Za-z0-9._-]*' .) || found=$?
# The root .git of a git worktree is a file naming its gitdir by absolute path; that one file is exempt, and a .git
# file at any other depth is scanned.
filtered=0
hits=$(printf '%s\n' "$hits" | grep -v '^\./\.git:') || filtered=$?
[ "$filtered" -le 1 ] || found=$filtered
case $found in
0 | 1)
	if [ -n "$hits" ]; then
		printf '%s\n' "$hits" >&2
		echo 'an absolute home path is present (lines above)' >&2
		status=1
	fi
	;;
*) echo 'the home-path scan could not read the tree' >&2; status=1 ;;
esac

[ "$status" -eq 0 ] && echo "ok: $skills skills; frontmatter, links, installation files, home paths"
exit "$status"
