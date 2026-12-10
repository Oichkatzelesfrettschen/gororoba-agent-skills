---
name: test-hardware-safely
description: Run live hardware, kernel-module and driver probes without wedging or bricking the host - baseline capture, loader identity, gate-off controls and exact arming tokens, privileged register access guards, off-box logs over netconsole or a serial console, boot IDs, paired runs and hashed evidence bundles, with build, runtime, conformance and silicon evidence kept separate. Use before any test that touches a real device, a register, a flash chip, a serial console or a freshly built driver.
---

# Test Hardware Safely

## Operating rule

Build success, loader reachability, runtime success, conformance
success, and real-system evidence are separate tiers; a later tier is
never proven by an earlier one. Probes escalate through explicit gates,
and each rung retains its evidence. A probe exists to find the
prerequisite the static analysis missed -- the gate-off control gives
the known-good baseline, the gate-on run does the new work, and the
diff between them is the finding.

## Validation ladder

1. Identify the exact target: prefix, binary, config, device, service,
   or host.
2. Record the baseline before any probe: version or commit, loaded
   modules or shared objects, relevant environment, kernel or service
   logs, expected artifact paths.
3. Before the first command that runs on or opens the physical target (a preflight, a gate-off control or a smoke),
   obtain the operator's authorization naming the target and the run; steps 1, 2 and 4 read files and run offline.
   Then run a no-side-effect or no-submit preflight when one exists.
4. Prove loader or routing correctness: inspect the resolved binary,
   library, and config; record hashes; reject mixed-prefix or
   mixed-version runs.
5. Run the smallest runtime smoke that exercises the intended path, within the authorized run.
6. Capture logs before and after each rung.
7. Escalate one or two leaves at a time; stop on the first unexplained
   hazard.
8. Classify every failure: setup or loader failure, unsupported
   capability or contract boundary, implementation defect, oracle
   issue, or system/hardware hazard.

## The probe shape

A probe is a small standalone binary linked against the user-mode
loader of the surface under test. It:

1. Reports the environment it observed -- device name, build, exposed
   capability bits -- one `key=value` line per fact, so the runner
   greps verdicts without parsing prose.
2. Walks a small exhaustive case set: one admissible case that should
   succeed end-to-end, and one case per rejection class that should
   fail with a recognizable reason.
3. Walks the output and instrumentation conventions in
   `references/probe-conventions.md`: unbuffered stdout, one print per
   step, greppable `key=value` lines, runtime introspection on the
   entrypoints under test, the API's diagnostic messenger registered,
   and the boot identifier read around the run. Those rules are shared
   with `find-root-cause-of-failures` and stated once in that file.

## The runner

- Pin every loader path explicitly; never inherit. Unset the loader
  environment at the top of the gated run, then set it to the exact
  install prefix and manifest under test -- a stale inherited path
  silently loads a different implementation and invalidates the run.
- Two passes per probe: a gate-off pass with no opt-in (the
  conformance control: the feature must not be exposed) and a gate-on
  pass with the explicit opt-in. Capture rc, stdout, stderr for each.
- Capture the kernel or journal log and the boot identifier before and
  after each pass, per the boot-identifier rule in
  `references/probe-conventions.md`.
- Long runs on a remote host ride a copied script in a detached
  terminal session, never an inline heredoc over the connection: write
  the script locally, copy it over, launch detached, poll the log.
- On emulated targets, an io_uring-backed disk layer fails under the
  default locked-memory limit; per-drive `aio=threads` is the
  deterministic privilege-free control, and raising the memlock limit
  in the launching shell is the fallback (lowering it never helps).

## Hazard gates

A hazardous path opens on one exact arming token that its declaration
documents, such as `RUNTIME_HAZARD_ACCEPTED=1`. Unset, empty, and every other
value stay closed, and the presence of an environment variable is not consent.
A token opens the path for one run, whatever its form: a fixed value such as
`RUNTIME_HAZARD_ACCEPTED=1` is set by the operator for that run, and an issued
token is issued for it. A token recorded by an earlier run, in a log, a note
or a handoff, is not consent for the next run, whatever the record says about
reuse: the next run takes the operator's word for it.
A selector whose zero or `-1` is a meaningful value (an index with a `-1`
no-selection sentinel, where zero selects the first entry; a mask where zero
selects the baseline) takes a separate arming variable, so no magic value of
the selector doubles as consent. Read the declaration before assuming a value
is inert: a gate guarding `idx < 0 || idx >= ARRAY_SIZE(...)` performs the
access at zero.

A gate protecting a path that can hang or damage state states its risk before
the run and preserves its pre-run baseline. When the gate-off control exposes
the feature anyway, the conformance posture is broken and the gate-on results
are contaminated: stop, file that finding first, and re-run only after the gate
is fixed.

## Privileged register access guards

A tool that maps a control aperture, `/dev/mem`, a BAR, or a PCI resource file
and reads or writes live registers as root can wedge the machine on one wrong
offset. Gate each access in three layers that each hold before the access
reaches hardware:

- Structure: bound a byte span, not a start offset. A four-byte read that begins
  outside a forbidden window can end inside it. Refuse a span the mapping does
  not cover.
- Evidence: refuse any span that touches the registry's forbidden-read table.
  The guard compares against the table's read-policy class, which is the
  authority, and stands independently of any generated safe-name table, so a bad
  regeneration or hand edit cannot expose a wedge offset.
- Consent: refuse every write absent the exact arming token above. A new write
  path names the register, the field, the restore sequence, and the recovery if
  the write is wrong, because a write has no undo.

Preflight decides every argument-driven refusal (gate, parse, arity, name
resolution, alignment, span, index range) before the device is found and the
aperture is mapped, so a refusal never follows a privileged mapping and stays
observable on a host without the device. Preflight classifies every argument
vector, including the empty one and one naming an unimplemented command. The
accessor applies the span checks to every transaction as a backstop, so a caller
that skips preflight still cannot reach a refused span. The caller propagates
the verdict: a refusal prints no value line and reaches the exit status.

A read path counts matches, observations, and skips separately: a pattern that
matches no register, a refused read, and a register withheld with nothing
observed all fail the command, and a completed read succeeds. Parse every
argument as strictly as an offset, because a parser that normalizes a malformed
device selector into zero reaches silicon the operator never named. An index
register pair addressed through its own index and data registers stays outside
the aperture guard. A discovered hang, stall, or reset-required offset lands in
the registry and in the guard in the same change. Apply a chip-family register
table only to the device IDs that family covers; the forbidden-span floor stays
on for every device because it only refuses.

## Evidence conditions for hard-lock runs

- A run that can freeze the target streams its evidence off the box before the
  freeze. On-box writes sit in the page cache and vanish, and the journal stops
  flushing seconds early. Use netconsole or a serial console, prove it carries
  the target's kernel messages before the hazardous step, and persist the stream
  on the listener.
- Debug builds change timing and allocator behavior. Take conformance and
  silicon evidence from a release build, and pin one install prefix per run.

## Retained bundle

One bundle per retained run: the command, environment, versions,
stdout, stderr, exit status, pre and post logs, an interpretation
note, and a hash manifest that excludes itself, written last and verified with
`sha256sum -c` from the bundle root; an edit after sealing is an integrity
defect, and each claim in the interpretation note names an artifact inside the
bundle. Keep test inputs and diagnostic outputs; exclude compiled probe binaries (they are build
artifacts). Generalize private paths and hosts before hashing.
Committed docs use repo-relative paths.

## Mirroring into the canonical tree

A probe leaves a scattered working footprint in a scratch directory;
mirroring files it into the project's canonical evidence tree by
artifact type without disturbing the workbench:

1. Read the convention first: list sibling files in each candidate
   subdir and match their naming; the tree already encodes a
   convention.
2. The verdict doc gets a durable mechanism name in the findings area,
   never the scratch name, with a one-line provenance header naming
   the scratch source.
3. No-clobber into any shared directory: an existing file a peer might
   own is skipped and reported, never overwritten. The one exception
   is a finding this run authored and is deliberately re-syncing.
4. One dated results bundle per mirror, self-describing, matching the
   tree's bundle-name convention so its indexer finds it.
5. The scratch workbench stays in place; mirroring is additive, and
   committing the mirrored files is a separate explicit step.
6. Report the mapping: one line per artifact and destination, plus
   every skip.

## Completion gate

A validation is complete when a reviewer can answer from the bundle
alone: what exact thing ran, what exact implementation loaded, what
changed between pre and post state, whether the expected path was
reached, what passed or failed, and what the next falsifier is.

## Tools

`references/tool-inventory.md` lists the platform-inspection, bus,
serial-console, and host-audit packages this skill draws on with their
real launcher names. Read-only inspection through the kernel's own
interfaces (sysfs, procfs, DMI tables, `lspci`, `lsusb`, sensors, and
identity queries of a storage device) needs no gate, and neither does
`cpuid`, an unprivileged CPU instruction. A
direct read of hardware is gated: a register, a BAR, PCI configuration
space through `setpci`, an MSR, an I2C device, a Super-I/O chip, a flash
chip, memory through a DMA tool, or a target through a JTAG, SWD or
serial-programmer probe. A tool with a guard passes the span and
forbidden-read checks above; a stock tool that has none (`rdmsr`,
`i2cdump`, `superiotool`, `flashprog`, `chipsec-util`, `pcileech`,
`openocd`) is a hazardous path of its own: it runs through a declared wrapper that
enforces the arming token, or on the operator's authorization naming the
target and the address scope; either way the consent covers one run.
Anything that writes a register, a bus device, or a flash chip takes
the exact opt-in value and a stated recovery path.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
