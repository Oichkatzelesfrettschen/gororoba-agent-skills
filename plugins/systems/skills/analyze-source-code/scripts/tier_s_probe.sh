#!/bin/sh
set -eu

if [ "$#" -lt 2 ]; then
   echo "usage: tier_s_probe.sh <repo-root> <path> [path ...]" >&2
   exit 2
fi

repo_root=$1
shift

case "$repo_root" in
/*) ;;
*) echo "repo root must be absolute: $repo_root" >&2; exit 2 ;;
esac

case_dir=$(mktemp -d "${TMPDIR:-/tmp}/tier-s-probe.XXXXXX")

(
   cd "$repo_root"
   for path in "$@"; do
      if [ -d "$path" ]; then
         find "$path" -type f \( -name '*.c' -o -name '*.h' -o -name '*.cc' -o -name '*.cpp' -o -name '*.hpp' -o -name '*.rs' \)
      elif [ -f "$path" ]; then
         printf '%s\n' "$path"
      fi
   done | sort -u > "$case_dir/files.list"
)

printf 'case_dir=%s\n' "$case_dir"
printf 'file_count='
wc -l < "$case_dir/files.list"

for tool in clangd rust-analyzer gtags global cscope ctags ast-grep weggli tree-sitter semgrep cflow lizard rg git; do
   if command -v "$tool" >/dev/null 2>&1; then
      printf 'tool\t%s\t%s\n' "$tool" "$(command -v "$tool")"
   else
      printf 'missing\t%s\n' "$tool"
   fi
done

(
   cd "$repo_root"
   if command -v ctags >/dev/null 2>&1; then
      ctags -f "$case_dir/tags" --kinds-C=+px --kinds-C++=+px -L "$case_dir/files.list" 2>"$case_dir/ctags.stderr" || true
   fi
   if command -v cscope >/dev/null 2>&1; then
      cscope -b -q -k -i "$case_dir/files.list" -f "$case_dir/cscope.out" 2>"$case_dir/cscope.stderr" || true
   fi
   if command -v gtags >/dev/null 2>&1; then
      mkdir -p "$case_dir/gtags"
      gtags -i -f "$case_dir/files.list" "$case_dir/gtags" 2>"$case_dir/gtags.stderr" || true
   fi
)

find "$case_dir" -maxdepth 2 -type f -printf '%p\t%s\n' | sort
