# Probe conventions

How a probe emits its output, how a run bounds its blast radius, and what a
retained run records. These rules
are shared by `test-hardware-safely` and `find-root-cause-of-failures`: a probe
written for a hazardous run and a probe added to localize a crash are the same
artifact, and both are read by a grep rather than by a human.

## Output shape

- Unbuffered stdout, one print per step. Block-buffered output is lost on a
  fatal signal, so the last printed step is the localization. A probe that
  buffers tells you nothing about where it died.
- One `key=value` fact per line, each carrying a greppable tag, so verdicts
  extract mechanically instead of by reading prose.
- Report the observed environment before the work: device name, build, exposed
  capability bits. What the probe saw is part of the result.
- Call the runtime introspection primitive on the entrypoints under test, so a
  missing entry is named in the output rather than hidden in a downstream
  crash. Register the API's diagnostic messenger where one exists, so the
  implementation's own error text lands beside the return codes.
- Verdicts come from the full captured log. A truncated view turns missing tail
  lines into phantom dropped operations.

## Debug-logging helpers do not carry probes

A logging macro that compiles to nothing in an optimized build carries no
evidence. Use an unconditional stderr print, then confirm the probe reached the
loaded binary by grepping the binary for its tag. A probe you cannot find in the
shipped bytes did not run.

## The boot-identifier rule

Read the system boot identifier before and after every probe run. A stable value
shows boot continuity, not the fault's location: a kernel or device fault can
occur within one boot, so kernel logs and device-reset evidence place it. A changed value is its own finding, and
the next probe waits for a clean window.

## Probe lifetime

Probe patches revert the moment the answer is extracted. The finding carries the
probe output, never the probe code.

## Run record

A retained run carries an `outcome.json` that a reader parses without reading
the logs. Its fields:

- `bundle`: the bundle's own name.
- `timestamp_utc`: the run start in UTC.
- the install prefix the loader paths pointed at.
- per pass (gate-off control, gate-on test): `rc` and `expect`, the result
  success would look like, so a reader compares the two without rerunning.
- `boot_id_stable`: true when the boot identifier read before and after the
  run matched.
- the headline grep of per-case verdicts.

The hash manifest is built last, after every other file is final, and excludes
itself:

```sh
find . -type f ! -name bundle_hashes.sha256 -exec sha256sum {} + \
  | sort -k2 > bundle_hashes.sha256
```

`sha256sum -c bundle_hashes.sha256` from the bundle directory verifies the
manifest.
