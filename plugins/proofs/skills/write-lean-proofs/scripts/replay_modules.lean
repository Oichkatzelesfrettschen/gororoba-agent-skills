/-
Copyright (c) 2023 Kim Morrison. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE-APACHE.txt.
Authors: Kim Morrison, Sebastian Ullrich

`replayFromImports` is copied verbatim from `src/LeanChecker.lean` of the Lean repository at commit
4e48c961a (2026-11-22), the last version before `leanchecker` kept its export mode alone
(https://github.com/leanprover/lean4, Apache License 2.0). The driver below it belongs to this skill.
-/
import Lean.CoreM
import Lean.Replay

open Lean

/-!
# Kernel replay of named modules

Each argument names one module. The driver replays the module from its imports with the kernel, as
`leanchecker` did at Lean 4.35, without the walk over every object file of the search path that
`leanchecker` ran per target to resolve a module-name prefix: a named module replays exactly itself, and a name
that is a prefix of other modules (the root module) replays only its own object. It prints
`PASS M` or `FAIL M: error` per module, with the kernel's error as `leanchecker` reported it,
and the exit code is 1 when any module fails, 2 when none is named. A module whose private or
server part is missing fails.

Run it as `lake env lean --run SKILL_DIR/scripts/replay_modules.lean M...` from the project directory,
after `lake build`: `lake env` supplies `LEAN_PATH` and the sysroot once.
-/

unsafe def replayFromImports (module : Name) : IO Unit := do
  let mFile ← findOLean module
  unless (← mFile.pathExists) do
    throw <| IO.userError s!"object file '{mFile}' of module {module} does not exist"
  -- Load all module data parts (exported, server, private)
  let mut fnames := #[mFile]
  let sFile := OLeanLevel.server.adjustFileName mFile
  if (← sFile.pathExists) then
    fnames := fnames.push sFile
    let pFile := OLeanLevel.private.adjustFileName mFile
    if (← pFile.pathExists) then
      fnames := fnames.push pFile
  let parts ← readModuleDataParts fnames
  if h : parts.size = 0 then throw <| IO.userError "failed to read module data" else
  let (mod, _) := parts[0]
  let (_, s) ← importModulesCore mod.imports |>.run
  let env ← finalizeImport s mod.imports {} 0 false false (isModule := true)
  let mut newConstants := {}
  -- Collect constants from last ("most private") part, which subsumes all prior ones
  let lastPart := parts[parts.size-1].1
  unless lastPart.constNames.size == lastPart.constants.size do
    throw <| IO.userError s!"module {module} has {lastPart.constNames.size} constant names but {lastPart.constants.size} constants"
  for name in lastPart.constNames, ci in lastPart.constants do
    if newConstants.contains name then
      throw <| IO.userError s!"module {module} declares '{name}' more than once"
    newConstants := newConstants.insert name ci
  discard <| env.toKernelEnv.replay newConstants
  env.freeRegions

/-- A file of the module system keeps its proofs in the `.olean.private` part: the `.olean` part
holds each theorem as an axiom. `replayFromImports` reads the parts it finds, so a missing part
would pass unchecked proofs. -/
unsafe def requireParts (module : Name) : IO Unit := do
  let mFile ← findOLean module
  unless (← mFile.pathExists) do return
  let (data, region) ← readModuleData mFile
  let isModule := data.isModule
  region.free
  if isModule then
    for level in [OLeanLevel.server, OLeanLevel.private] do
      let part := level.adjustFileName mFile
      unless (← part.pathExists) do
        throw <| IO.userError s!"object file '{part}' of module {module} does not exist"

unsafe def main (args : List String) : IO UInt32 := do
  if args.isEmpty then
    IO.eprintln "usage: lake env lean --run replay_modules.lean MODULE..."
    return 2
  initSearchPath (← findSysroot)
  let mut rc : UInt32 := 0
  for a in args do
    let m := a.toName
    if m.isAnonymous then
      IO.println s!"FAIL {a}: not a module name"
      rc := 1
    else
      try
        requireParts m
        replayFromImports m
        IO.println s!"PASS {a}"
      catch e =>
        IO.println s!"FAIL {a}: {e}"
        rc := 1
    (← IO.getStdout).flush
  return rc
