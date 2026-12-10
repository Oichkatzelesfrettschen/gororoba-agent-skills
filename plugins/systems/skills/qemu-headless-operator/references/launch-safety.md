# QEMU launch, storage, network, and evidence safety

Read for new launch construction, mutable media, external connectivity,
startup failures, shutdown escalation, or retained evidence.

## Preflight

Record the executable path, QEMU and `qemu-img` versions, package owner, binary
hash when evidence identity matters, and available accelerators. Pin the machine
type instead of using `pc` or `q35` aliases when replay compatibility matters.
An older machine type under a newer QEMU binary preserves guest-visible machine
compatibility; it does not reproduce the older QEMU implementation byte for
byte.

Resolve each image and its backing chain:

```sh
qemu-img info --backing-chain --output=json BASE
```

Create a disposable overlay with explicit formats:

```sh
qemu-img create -f qcow2 -F BASE_FORMAT -b /absolute/BASE RUN/guest.qcow2
qemu-img info --backing-chain --output=json RUN/guest.qcow2
```

Hash or stat retained bases before and after. Do not combine global `-snapshot`
with a block topology whose temporary-write semantics are unclear. Never run
`qemu-img check`, amend, rebase, resize, convert-in-place, or host-mount a live
image.

Before any media mutation, enumerate QEMU holders from `/proc/<pid>/cmdline` and
resolve relative `file=` paths against `/proc/<pid>/cwd`. A stale PID file is not
proof that no process owns the image; a live PID file is not proof that its PID
still belongs to QEMU.

## Runtime ownership

Use one mechanism-named run directory per launch. Place PID, QMP/HMP/VNC
sockets, overlay, serial, stdout, stderr, captures, and command receipt under
that ownership boundary. Refuse an existing nonempty run directory unless the
project defines a resume protocol.

Linux Unix-domain paths are limited to roughly 108 bytes. Keep QEMU socket paths
short enough before launch; a client-side alternate path cannot repair a bind
failure. Wait for both socket existence and a successful QMP handshake. Treat
QEMU exit before readiness as startup failure and preserve stderr. Make the
controller propagate launch and readiness failures; a later diagnostic command
must not mask QEMU's nonzero exit status.

If the execution sandbox denies Unix-socket bind/connect or `/dev/kvm` access,
request narrowly scoped approval for the intended QEMU or control command. Do
not change the display surface, accelerator, storage contract, or host boundary
to evade the denial.

Use `-daemonize` only with a PID file and redirected logs. For durable long runs,
prefer the local tmux job workflow so output and termination ownership survive a
disconnected session.

## Network boundary

Default to no network:

```sh
-nic none
```

For bounded guest networking:

```sh
-netdev user,id=net0,restrict=on -device DEVICE,netdev=net0
```

`restrict=on` disables normal external connectivity until explicit guest- or
host-forward rules permit it. Record every forward. TAP, bridges, namespaces,
vhost, multicast, passthrough, privileged ports, and firewall changes alter the
host boundary and require project-specific design and authorization. Never
silently fall back from KVM to TCG for a performance or timing claim; record the
actual accelerator from QMP `query-kvm` or equivalent evidence.

Bind QMP, HMP, serial, and VNC to Unix sockets where practical. If TCP is
required, bind loopback explicitly. Do not expose unauthenticated QMP or HMP to
a network: they provide VM control equivalent to the QEMU process's authority.

## Stop escalation

Use the least disruptive stop compatible with the evidence goal:

1. Guest-native shutdown or QMP `system_powerdown`; wait for `SHUTDOWN` and
   process exit.
2. QMP `quit` after a bounded deadline when guest persistence is disposable or
   the forced boundary is part of the result.
3. SIGTERM after control-plane failure.
4. SIGKILL only after another bounded deadline.

Record the chosen boundary and whether disk flush or guest shutdown was
observed. Never interpret QEMU exit zero alone as guest success.

## Minimum receipt

Retain or report:

- exact argv and relevant environment;
- executable path, version, optional binary hash, and accelerator observation;
- machine, CPU, SMP, RAM, firmware, display, input, storage, serial, and network
  topology;
- media paths, declared formats, backing chain, and retained-base hashes;
- PID and control endpoints;
- QMP greeting/capability success, query results, and decision-bearing events;
- serial, stdout, stderr, screenshots, and input actions used for conclusions;
- start time, bounded waits, timeout state, exit code, and stop classification;
- explicit non-claims, especially performance, hardware equivalence, data
  persistence, networking, and unobserved guest readiness.
