---
name: qemu-headless-operator
description: Launch, inspect, navigate, and stop QEMU system guests without a host window by using QMP, monitor sockets, serial logs, framebuffer captures, or local VNC. Use for direct QEMU operation and guest UI automation; use a guest- or project-specific skill as an additional layer when one exists.
---

# QEMU Headless Operator

Operate the guest through explicit control, observation, and evidence surfaces.
"Headless" means no host window; it does not require a text-only guest.

## Establish the Live Contract

1. Read applicable `AGENTS.md` files and the project launcher before composing a
   replacement command. Project runners own guest topology and evidence rules.
2. Record `command -v qemu-system-ARCH` for the guest's architecture (for example `qemu-system-x86_64`; QEMU from
   the distribution's package or qemu.org), `--version`, package owner, machine type,
   accelerator, CPU, RAM, devices, firmware, media paths and formats, and QEMU
   argv. Query `-machine help`, `-device help`, or `-display help` instead of
   assuming the installed build exposes a feature.
3. Resolve every disk with `qemu-img info --output=json`. Preserve immutable or
   retained media through a disposable overlay; never infer image format from a
   filename or attach a retained base read-write.
4. Check for an existing QEMU process holding the image before creating,
   replacing, mounting, or rebasing any overlay. Match process argv from
   `/proc`, not an unanchored `pgrep` that can match the controller shell.

## Select the Smallest Complete Surface

- Serial appliance or kernel console: use explicit `-serial` or `-chardev`.
  Use `-nographic` only when its serial/parallel redirection and stdio monitor
  multiplexing are intended.
- Graphical guest without a host window: use `-display none`, QMP, and
  framebuffer captures. QEMU still emulates the graphics card.
- Machine automation: use QMP. Complete the greeting and `qmp_capabilities`
  handshake, attach request IDs, correlate replies, and retain asynchronous
  events.
- Interactive fallback: use HMP on a Unix socket for concise `info`, `sendkey`,
  or `screendump` work. Prefer QMP commands for reusable automation.
- Continuous visual interaction: use VNC on a Unix socket or loopback only.
  Use authentication and encryption for any non-local exposure.

Read [control-surfaces.md](references/control-surfaces.md) for QMP, keyboard,
pointer, framebuffer, VNC, and LLM visual-inspection procedures. Use
`scripts/qmp_control.py` instead of rebuilding the QMP handshake in shell.

## Launch Safely

Create a unique, mechanism-named run directory with `mktemp -d /tmp/NAME.XXXXXX` (mode 0700, so another user can
neither pre-create nor reach a socket in it) and keep Unix socket paths short. A launching script installs a
cleanup trap that ends the guest when a later step fails, after confirming from `/proc/PID/cmdline` that the PID
in the PID file still belongs to QEMU. Pin a versioned
machine type when repeatability matters. Give every mutable run its own overlay,
PID file, QMP socket, logs, and capture directory. Default to `-nic none`; when
networking is required, start with a restricted user backend and add forwarding,
TAP, bridge, vhost, or passthrough only when the task requires its side effects.

```sh
qemu-system-i386 \
  -machine pc-i440fx-11.0,accel=kvm:tcg \
  -cpu qemu32 -smp 1 -m 1024 -vga cirrus \
  -drive file=RUN/guest.qcow2,if=ide,format=qcow2,aio=threads \
  -boot c -nic none \
  -serial file:RUN/serial.log \
  -qmp unix:RUN/qmp.sock,server=on,wait=off \
  -monitor unix:RUN/hmp.sock,server=on,wait=off \
  -display none -no-reboot -pidfile RUN/qemu.pid
```

This is a shape, not a guest topology. Preserve the project machine, devices,
firmware, boot order, and storage contract. Read
[launch-safety.md](references/launch-safety.md) when creating overlays,
exposing sockets or networking, diagnosing startup failures, or retaining an
evidence record.

## Navigate by Observation

1. Wait for socket readiness and `query-status`; a socket file alone does not
   prove that QEMU accepts commands.
2. Capture a framebuffer and inspect the actual pixels. Convert PPM to PNG only
   when the image viewer requires it; preserve the original capture when it is
   evidence.
3. Classify placeholder, firmware, bootloader, setup, desktop, dialog, crash,
   and blank-screen states before input. A successful `screendump` can still say
   that the guest has not initialized its display.
4. Inject the smallest keyboard or pointer action, recapture, and prove the
   expected state transition. Do not type credentials, accept licenses, format
   disks, or dismiss destructive dialogs without corresponding authorization.
5. Prefer readiness predicates, QMP events, guest markers, or pixel changes to
   fixed sleeps. Bound every wait and record timeout outcomes.

Serial silence is not graphical failure, and a responsive framebuffer is not
guest-service readiness. Use independent observables for each claim.

## Stop and Report

Request guest shutdown when guest state matters; observe `SHUTDOWN` and process
exit. Use QMP `quit` only as a bounded control-plane stop, then TERM and KILL as
explicit timeout escalations. Report whether the exit was guest-driven, QMP-
forced, terminated, or killed. Verify retained base hashes after the run and
record overlay disposition without deleting evidence outside the task scope.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
