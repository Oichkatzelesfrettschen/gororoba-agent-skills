# POSIX shell automation

Idioms for automation scripts that run under `sh` or dash.

- Guard a dot-source with `if [ -r ./file ]; then . ./file; fi`, because dash exits the
  script when `. file` finds nothing and `2>/dev/null` hides the reason. A name without a slash is searched on
  `PATH`, and `[ -r file ] && . file` as the last command of a script or function returns 1 for an absent file.
- Close descriptors in a child shell, `sh -c 'exec "$0" "$@" 8>&- 9>&-' CMD
  ARGS`; dash applies a simple command's `8>&-` in the parent's fd table for
  the child's whole runtime.
- Start with `set -eu`; quote variables; make steps idempotent; keep default
  output quiet; confine writes to the intended directories; install a cleanup
  trap; run `shellcheck -S error`.
- Resolve `PYTHON=${PYTHON:-python3}` once and `export PYTHON` when a child
  shell runs it; unexported, every command exits 127.
