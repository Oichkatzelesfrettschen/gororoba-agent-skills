# gororoba-agent-skills

Agent skills packaged as Claude Code plugins, one plugin per bundle.
Every file in this repository is generated.

## Plugins

### orchestration

Delegating to agent CLIs and subagents, adversarial review, behavioral red-team trials of skills, claim verification, landing changes, long jobs, instruction files, POSIX automation and repository gates.

- [add-repository-quality-checks](plugins/orchestration/skills/add-repository-quality-checks/SKILL.md): Repository quality-gate work for linters, tests, artifact and schema verifiers, Make or CI integration, emoji-free text enforcement, warnings-as-errors, and offline tests.
- [consult-session-counsel](plugins/orchestration/skills/consult-session-counsel/SKILL.md): Consult a second reader at the decision points of a task and seat a last reviewer that rules on every finding.
- [drive-external-agent-clis](plugins/orchestration/skills/drive-external-agent-clis/SKILL.md): Drive external agent CLIs from an orchestrating session.
- [land-changes-through-pr](plugins/orchestration/skills/land-changes-through-pr/SKILL.md): Git worktree and pull-request mechanics.
- [maintain-agent-instructions](plugins/orchestration/skills/maintain-agent-instructions/SKILL.md): Edit or audit AGENTS.md, CLAUDE.md, MEMORY.md and skills for context cost.
- [orchestrate-claude-subagents](plugins/orchestration/skills/orchestrate-claude-subagents/SKILL.md): Decide whether and how a Claude Code session delegates to Claude subagents at the lowest token cost that still gets the result.
- [red-team-agent-skills](plugins/orchestration/skills/red-team-agent-skills/SKILL.md): Behavioral red team of an agent skill.
- [run-and-watch-long-jobs](plugins/orchestration/skills/run-and-watch-long-jobs/SKILL.md): Start and watch work that runs longer than one turn.
- [verify-claims-and-review-work](plugins/orchestration/skills/verify-claims-and-review-work/SKILL.md): Claim-to-evidence verification and field-aware skeptical review of code, proofs, findings, documentation, conjectures, debugging notes, vendor and capability claims, and plans.

### proofs

Lean 4 and Rocq proof work with a stated verdict rule, and extraction of proved Rocq definitions to running code.

- [extract-verified-rocq-code](plugins/proofs/skills/extract-verified-rocq-code/SKILL.md): Turn proved Rocq definitions into running code and state what the result rests on.
- [write-lean-proofs](plugins/proofs/skills/write-lean-proofs/SKILL.md): Lean 4 and Mathlib proof work at Lean 4.38 and Lake 5.
- [write-rocq-proofs](plugins/proofs/skills/write-rocq-proofs/SKILL.md): Rocq Prover (formerly Coq) proof work at Rocq 9.3.

### research-computation

Exact, reproducible research Python: arithmetic choice, record scripts, controls that can fail.

- [write-exact-research-python](plugins/research-computation/skills/write-exact-research-python/SKILL.md): Research Python for mathematics, physics and quantum computations whose results must be exact, reproducible and checkable.

### quantum-hardware

Pricing, dry-running, submitting and analyzing jobs on IBM Heron, IQM Garnet, Quandela Belenos and Quantum Inspire Tuna-17.

- [program-quantum-hardware](plugins/quantum-hardware/skills/program-quantum-hardware/SKILL.md): Price, dry-run, approve, submit, collect, reconcile, recover and analyze quantum hardware and emulator jobs on four providers.

### systems

Source and binary analysis, root-cause analysis, safety-gated hardware tests, driver and compiler changes, firmware images, lab-network discovery, headless QEMU and technical manuals.

- [analyze-source-code](plugins/systems/skills/analyze-source-code/SKILL.md): Source and binary analysis across text, symbol, and structural search, static analysis, ABI inspection, decompilation, symbolic execution, and fuzzing.
- [change-drivers-and-compilers](plugins/systems/skills/change-drivers-and-compilers/SKILL.md): Source-backed driver, compiler, runtime, and shader change workflow from governing rule through execution path, minimal complete patch, warning cleanup, and runtime or conformance proof.
- [extract-firmware-images](plugins/systems/skills/extract-firmware-images/SKILL.md): Read-only firmware and image analysis for ROMs, disk images, flash dumps, memory images, and unknown blobs through carving, structure parsing, registry inspection, recovery, pattern search, and binary comparison.
- [find-devices-on-lab-network](plugins/systems/skills/find-devices-on-lab-network/SKILL.md): Find the addresses, names, open ports and services of machines on a lab network the operator owns or administers, and capture or decode its traffic.
- [find-root-cause-of-failures](plugins/systems/skills/find-root-cause-of-failures/SKILL.md): Falsification-driven RCA for crashes, hangs, flaky or failing tests, builds, wrong output, performance regressions, loader identity, and merged-but-inactive fixes.
- [qemu-headless-operator](plugins/systems/skills/qemu-headless-operator/SKILL.md): Launch, inspect, navigate, and stop QEMU system guests without a host window by using QMP, monitor sockets, serial logs, framebuffer captures, or local VNC.
- [test-hardware-safely](plugins/systems/skills/test-hardware-safely/SKILL.md): Run live hardware, kernel-module and driver probes without wedging or bricking the host.
- [write-technical-manuals](plugins/systems/skills/write-technical-manuals/SKILL.md): Source-grounded documentation suites for user guides, manual pages, programming guides, hardware references, and parts lists.

## Install

1. In Claude Code, add this repository as a plugin marketplace:

   ```
   /plugin marketplace add Oichkatzelesfrettschen/gororoba-agent-skills
   ```

2. Install each plugin you want (orchestration, proofs, research-computation, quantum-hardware, systems), for example:

   ```
   /plugin install orchestration@gororoba-agent-skills
   ```

3. Run `/plugin` to list what is installed.

## Requirements

- Claude Code with plugin support. Each skill names the tools it drives and how to check for them; a tool it
  names is optional until a step needs it.
- Several skills assume Linux and a POSIX shell. `red-team-agent-skills` needs bubblewrap with unprivileged user
  namespaces; `drive-external-agent-clis` uses whichever of `codex`, `agy`, `grok` and `opencode` you have.
- The skills are written so that a step that spends money, runs a provider job, touches hardware, pushes, deletes
  or publishes asks for your approval first. Read a skill before you rely on it.

## Companion repositories

Several skills cite measured results and worked examples from four public repositories under the same account.
Only the `quantum-hardware` plugin needs one installed:

- [gororoba-quantum](https://github.com/Oichkatzelesfrettschen/gororoba-quantum): quantum circuits, provider runners and their
  records. Each `quantum-hardware` procedure drives its scripts, so work from a clone with its Python environments
  built as its `docs/PYTHON.md` describes, and with provider accounts of your own.
- [gororoba-math](https://github.com/Oichkatzelesfrettschen/gororoba-math): Lean 4 and Rocq proofs; the `proofs` plugin cites its
  measurements and works on any Lean or Rocq project.
- [gororoba-open](https://github.com/Oichkatzelesfrettschen/gororoba-open): Rust computation and physical forward models.
- [gororoba-alpoge-replay](https://github.com/Oichkatzelesfrettschen/gororoba-alpoge-replay): kernel replay evidence for a
  large Lean proof; `write-lean-proofs` cites its measurements.

In a skill that cites one of them:

- A path such as `docs/notes/...` or `results/...` is relative to the repository the sentence names.
- A ledger or pull-request number refers to that same repository.

## Your own notes

A skill may name three files that this repository leaves out, since they describe one setup:

- `references/local.md`: facts about your own hosts, accounts and tools.
- `references/incidents.md`: edge cases you meet, with their cause and fix.
- `references/outcomes.md`: dated, measured results.

Each skill works without them. Create one when you need it.

## Generated command help

In `write-lean-proofs` and `write-rocq-proofs`, the published `references/commands-generated.md` is a placeholder note. To write the real file from your
installed tools, run `sh scripts/capture-help.sh > references/commands-generated.md` from the skill's directory.

## Codex CLI

Two skills also carry `agents/openai.yaml` metadata for the Codex CLI.

## Checks

`sh ci/check.sh` runs the checks of the tree, and `sh ci/test.sh` runs its offline tests.

## Issues and license

Every file here is generated from a private source tree, so a pull request cannot merge as is; open an issue for a
defect or a suggestion, and a fix lands in the next regeneration. The skills are released under the MIT license
(`LICENSE`), except `scripts/replay_modules.lean` of `write-lean-proofs`, which holds code of Lean 4 under the
Apache License 2.0 (`scripts/LICENSE-APACHE.txt` beside it).
