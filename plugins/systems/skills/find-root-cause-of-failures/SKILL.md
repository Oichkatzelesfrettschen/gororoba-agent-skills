---
name: find-root-cause-of-failures
description: Falsification-driven RCA for crashes, hangs, flaky or failing tests, builds, wrong output, performance regressions, loader identity, and merged-but-inactive fixes. It links reproduction, ranked hypotheses, decisive probes, causal repair, and validation. Use when a failure needs its cause found before a fix, or a merged fix shows no effect.
---

# Find Root Cause Of Failures

## Operating rule

A deviation is the finding. The symptom is not patched until the
causal chain is mapped: what happened, what path produced it, what
alternatives were ruled out, and what evidence proves the fix. The
runtime result overrides every static review that declared the code
correct; a passing self-test only shows the self-test passes.

## RCA loop

1. Reproduce or preserve the symptom.
2. Record exact context: command, working directory, environment,
   version or commit, logs, and the loaded binary or module path.
3. Define expected behavior against actual behavior.
4. List interacting systems: build, runtime, configuration, cache,
   generated state, privilege, hardware, kernel, network, filesystem.
5. Split hypotheses into classes: setup or routing failure,
   unsupported capability or contract boundary, implementation defect,
   test or oracle defect, environmental or stateful failure.
6. Pick probes that falsify hypotheses cheaply; run them one at a time
   and preserve unexpected output.
7. Implement only after one hypothesis explains the symptom better
   than its competitors.
8. Validate the direct fix and the nearest regression surface.

## The five-layer template

```text
1. SYMPTOM         The observed failure: exit code, signal, the exact
                   log line or wrong-value diff, the reproduction
                   command verbatim.
2. PROXIMATE CAUSE The address, function, or line that produced it.
                   Instruction pointer zero is a NULL function-pointer
                   call; a non-zero pointer in the component's text is
                   a deref or assert; a pointer in libc is a NULL
                   parameter to a library call. For wrong data: the
                   first point where bytes diverge from expectation.
3. MECHANISM       Why this line produces the symptom in this state,
                   traced through the layers, each layer named.
4. CONTRIBUTING    The state, environment, version, prior-run residue,
   FACTORS         or upstream change that made the mechanism
                   reachable.
5. FALSIFIER       The single runnable observation that would prove
                   the mechanism hypothesis wrong.
```

## Instrument by question shape

Each question class has a cheapest decisive instrument; start there.

| Question shape | Instrument | Decisive property |
|---|---|---|
| The order and parameters of API calls | an API capture/replay tracer | the capture is the ground-truth call stream, replayable offline |
| App violates the contract vs implementation mishandles legal input | the API's validation layer | one run splits app-bug from implementation-bug before source is read |
| The values that flowed through a function on a slow or remote target | scripted batch debugger breakpoints with printf actions | one deployed script replaces a rebuild-and-print loop |
| When state X changed relative to event Y in execution order | an in-component print ladder (rules below) | prints interleave across layers in real order |
| Where an error result originates inside a deep helper chain | a one-time line/function wrap of the error-return macro at its first classification point | one edit names every producer site |
| Memory corrupted, freed early, or read past bounds | a sanitizer build, or a dynamic checker on the release build | names the corruptor deterministically; print ladders only see the victim |
| Which kernel-side path or event is involved | kernel tracepoints or dynamic probes on the syscall path | crosses the boundary userspace instruments stop at |

Deeper tool selection routes through `analyze-source-code`;
hazardous or stateful passes run under `test-hardware-safely`.

## Print-ladder rules

How a probe emits its output, how a logging helper that compiles to
nothing defeats it, when a probe patch reverts, and the boot-identifier
rule are shared with `test-hardware-safely` and stated once in its
[probe conventions](../test-hardware-safely/references/probe-conventions.md). Read that file before writing a
probe. The short form: unbuffered stdout, one print per step, a
greppable tag and one `key=value` fact per line, verdicts read from the
full log, and the probe patch reverted the moment the answer is out.

## Localization recipes

### Segfault at instruction pointer zero

A NULL function-pointer call, usually a dispatch-table gap. Backtrace
from the core dump: `coredumpctl gdb <binary>`, then `bt`; frame zero
sits at zero, frame one names the caller. A caller of `main()` with no
intermediate frame means a loader trampoline tail-called into a NULL
dispatch entry. Rebuild the binary with `-g` so each frame names its
source line. Unbuffered stdout with one print per step makes the last
printed step name the call that died. For an API entrypoint, query the
dispatch table directly at runtime and print present-or-NULL per
candidate: a NULL return proves the entry is unwired in seconds.

### A fix merged but the failure persists

The runtime is the ground truth and the merge is a hypothesis it
tests. Cheapest checks first: (1) the fix never reached the loaded
binary -- the build tree's commit decides, not the dev tree's, and on
ISA-constrained targets the binary must be built on-target; (2) the
loader picked a stale parallel install -- pin the loader variables
(`LD_LIBRARY_PATH`, `VK_ICD_FILENAMES`, `VK_DRIVER_FILES`) explicitly in
the probe runner, never inherited, and compare object and source
mtimes; (3) the fix wired some entrypoints and left others NULL -- the
dispatch-table query names the real prerequisite; (4) the fix is
correct but the runtime gates the path on a feature or version the
device leaves disabled -- the conditional predicates decide.

### A setting is present and has no effect

Cheapest checks first: (1) the setting stands at the wrong level or under a
wrong name -- many programs ignore unknown keys in silence, so compare its
nesting with the vendor's own example or schema before suspecting a restart;
(2) the program started before the file changed -- compare the file's mtime
with the start time (`systemctl show -p ActiveEnterTimestamp UNIT`, or
`ps -o lstart= -p PID`); (3) another file or an environment variable takes
precedence -- print the effective configuration where the program can.

### Wrong data, no crash

A wrong-data bug is a data-path bug: trace the same bytes at three
points -- the write or upload site, the internal storage after the
sync or copy that should carry them, and the readback site. The
disagreeing pair names the broken hop and exonerates everything else.
Classify the garbage: identical wrong bytes across cases point to a
deterministic stale source (wrong buffer, offset, or aliased view);
run-to-run variation points to uninitialized or raced memory. When
resources alias, print the backing-object identity at bind and at use:
wrong data beside correct-looking copies usually means reader and
writer hold different objects the API presents as one memory.

## Root-cause statement

```text
Symptom: <observable failure>
Expected: <contract or oracle>
Actual: <measured result>
Path: <control/data path>
Root cause: <minimal mechanism that explains the failure>
Ruled out: <important alternatives and evidence>
Fix: <mechanism-level change>
Validation: <commands or retained artifacts>
Residual risk: <what remains unproven>
```

## Discipline

- A rerun is an instrumented rerun; a bare rerun hoping for a pass
  only launders the deviation.
- When the runtime contradicts a static review, state the conflict
  explicitly and let the RCA decide which is right.
- Every candidate mechanism gets a named falsifier and a recorded
  CONFIRMED or REFUTED verdict with the observation; an abandoned
  mechanism without a refutation resurfaces and costs the
  localization again.
- Caches and generated files are interacting systems; the fix does not
  broaden to adjacent surfaces without evidence; workaround costs stay
  explicit.
- The finding cites the diagnostic output verbatim -- the
  present/NULL lines, byte-trace triples, debugger frames, boot
  identifiers. That verbatim output is what the next review reads.

## Done means

Another engineer can reproduce the symptom, see why the chosen root
cause dominates the alternatives, rerun the validation, and find the
durable fix or finding where it was captured.

## Tools

`references/tool-inventory.md` lists the debuggers, tracers,
profilers, and API-capture packages this skill draws on with their real
launcher names, including the debugger extensions that load from a
startup file rather than a command.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
