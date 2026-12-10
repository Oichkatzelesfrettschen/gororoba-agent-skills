---
name: change-drivers-and-compilers
description: Source-backed driver, compiler, runtime, and shader change workflow from governing rule through execution path, minimal complete patch, warning cleanup, and runtime or conformance proof. It covers graphics, kernel or userspace, JIT, compute, API feature, and command-submission work, and mapping what a legacy or fixed-function GPU can compute (opcode tables, register and cache limits, pipeline counts, format and numeric precision). Use when changing a driver, compiler, runtime or shader, or when asking what a GPU generation can compute.
---

# Change Drivers And Compilers

## Operating Rule

Keep conformance, stability, and evidence ahead of performance.  Build success
is only one gate; it does not prove API correctness, runtime reachability, or
hardware behavior.

## Buildout Workflow

1. Identify the exact contract:
   - API rule, ABI, spec section, compiler invariant, hardware limit, or test
     oracle
2. Map the source path:
   - frontend/API entry
   - lowering or translation
   - resource/state allocation
   - command or IR emission
   - runtime submission or execution
   - readback/result path
3. Separate claims:
   - advertised capability
   - accepted input
   - generated code or command stream
   - runtime behavior
   - conformance result
4. Inspect adjacent implementations, but adapt only the mechanism justified by
   the target contract.
5. Implement the smallest complete behavior change.
6. Clean warnings in touched surfaces and avoid unrelated reformatting.
7. Add targeted tests or probes at the lowest layer that can catch regression.
8. Build release-like and debug/instrumented configurations when risk warrants.
9. Run runtime or conformance leaves that prove the path is reached. A run that executes the changed driver on
   physical hardware, and any register, firmware or BIOS tool (`radeontool`, `umr`, `yaabe`), follows
   `test-hardware-safely` and waits for the operator's authorization naming the target and the run; a compile,
   a unit test, a software renderer or an emulator needs none.
   - On a hang-prone target, run a conformance suite through a
     subprocess-batching runner with one job (`deqp-runner run --jobs 1 --tests-per-group 1 --deqp BIN --output DIR`) and
     pre-skip known hang families, so a device reset attributes to one case.
10. Capture the result in code, docs, tests, evidence, or findings.

## Capability Discipline

For every exposed feature or advertised limit, verify all three layers:

| Layer | Question |
|---|---|
| Query | Does the API advertise exactly what is supported? |
| Create/compile | Does the implementation reject unsupported inputs early? |
| Execute | Does the generated/runtime path meet the advertised contract? |

If a feature cannot be made conformant, narrow or remove the advertisement
rather than accepting inputs that cannot execute correctly.

## GPU capability mapping

To establish what a legacy or fixed-function GPU can compute (which IR opcodes its driver exposes, which hardware
operations they map to, what precision its raster or ALU path keeps), read
[references/gpu-capability-mapping.md](references/gpu-capability-mapping.md): the mechanical extraction of the opcode
table and register encodings into a cited corpus, and what a decomposition records.

## Work across sibling checkouts

When the change spans a driver fork, a kernel tree, evidence repositories and packaging, read the workspace's own map
first (the `AGENTS.md` at its root) and then
[references/sibling-checkouts-and-evidence.md](references/sibling-checkouts-and-evidence.md): the test that separates an
independent checkout from a worktree, where each kind of change lands, and the evidence ladder for a GPU claim.

## Arch packaging source pins

- `pkgver` derives from the pinned source commit. Advancing the pin changes
  `pkgver` and resets `pkgrel` to 1; changing the recipe, dependencies, flags, or
  installed artifact against an unchanged pin increments `pkgrel`. A change
  outside the packaged source (an instruction or documentation file) moves
  neither and says so in the commit body.
- A pin names a peeled commit plus its tree object, never a tag or branch name,
  because both are mutable references. The pinned commit is reachable from the
  default branch before it enters the recipe; a squash or rebase merge rewrites
  the object ids a pull request head carried, and deleting that branch can leave
  a pre-merge pin unreachable.
- `.SRCINFO` tracks `PKGBUILD` (`makepkg --printsrcinfo`), and the checksums
  track patch bytes (`updpkgsums`) after every recipe or patch edit.
- `prepare()` applies patches with `patch -Np1 --fuzz=0`: fuzzy offsets absorb
  drift in the stack, so the release path refuses them. A patch added to or
  reordered in a series updates every list that names it (`dkms.conf` `PATCH[]`,
  the `source` and checksum arrays) together with `pkgrel`.
- The binary's version string identifies source; `pkgrel` identifies packaging
  and stays out of it.

## Warning Surface

Warnings near low-level code often signal real contract drift.  When touching a
surface:

- build with the repo's strict warning flags
- inspect compiler diagnostics across affected languages
- prefer type-correct fixes over casts that hide the issue
- update comments only when they carry durable mechanism information
- avoid source comments that mention review chronology, issue numbers, or local
  worktree history

## Validation Ladder

Choose the narrowest decisive gate first. Rungs 1 and 2 run offline; rungs 3 to 7 on physical hardware (an API
object or a preflight can initialize the device) wait for the operator's authorization of the target and the run,
under `test-hardware-safely`:

1. compile or static check for the touched unit
2. unit/self-test for the helper or translator
3. API object creation or compile-only probe
4. no-submit or no-side-effect runtime preflight
5. actual execution smoke
6. conformance leaf or focused suite
7. broader regression sweep

Stop and reclassify when a rung fails for a different reason than predicted.

## Done Means

The change is ready only when:

- query behavior and create/compile behavior agree
- the runtime path is proven or explicitly out of scope
- warnings are clean in touched code
- tests or probes cover the changed invariant
- skipped gates are named with reasons
- the PR or commit explains why the mechanism is correct

## Tools

`references/tool-inventory.md` lists the conformance suites, shader
compilers and validators, benchmark canaries, and the GPU register, display-path,
option-ROM and runtime-monitor packages this skill draws on with
their real launcher names -- the evidence sources that separate
"it builds" from "it runs correctly".

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).

