# Tool inventory: session persistence and remote transport

Each row is a package this skill draws on, named as Arch Linux packages it (other
distributions rename some); none is assumed installed, so check a launcher with
`command -v` before relying on it. The
`Runs as` column is the actual launcher name, which frequently
differs from the package name -- check this column before
concluding a tool is absent. A parenthesized `Runs as` cell is a note in place of a launcher, such as how the tool is
reached (a library, binding or plugin path to import or load, where its files live, how it is built), why the row
does not apply or the package is to be avoided, or `(unknown)` for a launcher not yet identified.

A row describes a package where it is installed, and the inventory spans more than one host: `command -v LAUNCHER` on
the current host decides presence, and a step that needs an absent launcher reports `not run` with the package name.

| Package | Runs as | Purpose |
|---|---|---|
| cargo-sweep | `cargo-sweep` | Reclaims target-directory space by artifact age or toolchain version after long builds |
| mosh | `mosh` | Resilient SSH-like remote shell for unstable lab links |
| openvscode-server | `openvscode-server` | Browser IDE for remote collaborator sessions |
| syncthing | `syncthing` | Peer-to-peer synchronization for traces, probes, and evidence bundles |
| tailscale | `tailscale`, `tailscaled` | WireGuard mesh overlay for remote lab access |
| tmate | `tmate` | Temporary shared terminal sessions for collaborator debugging |
| tmux | `tmux` | Terminal multiplexer for persistent sessions and long-running jobs |
| waypipe | `waypipe` | Wayland application forwarding for remote GUI tools |
| xpra | `xpra` | X11 and GUI application forwarding for remote analysis tools |
| zellij | `zellij` | Modern terminal multiplexer for structured remote operator sessions |
