# Sibling checkouts and the evidence ladder

## A workspace of sibling checkouts

A reverse-engineering workspace is often a shared directory of independent sibling checkouts and no project of its own.
Each sibling owns its rules in its own `AGENTS.md`; read that file before editing the sibling, and land each change in
the repository that owns the artifact: driver code in the driver fork, kernel code in the kernel source repository,
probes and result bundles in the evidence repositories, packaging in the packaging repositories. A directory that
carries a project `AGENTS.md`, a `README.md`, and its own `.git` is a sibling; `git rev-parse --git-common-dir`
returning `.git` confirms an independent checkout, and a worktree returns a path into its parent. The map of a given
workspace (which sibling owns what) belongs in the `AGENTS.md` at that workspace's root.

## Evidence ladder for GPU claims

Bind a claim to the highest available class: silicon evidence, then register
documents, then kernel source, then the packaging series, then retained
findings, then commentary. Name silicon by PCI ID and chip enum, and move no
behavior from one chip family to another without evidence for the target
hardware. A hardware verdict cites the evidence repository's bundle and the
commit of the code that ran.
