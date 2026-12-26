import Replay.Bogus
/-! A theorem in a module that only imports the corrupt declaration.
`scripts/replay_modules.lean Replay.Uses` accepts this module, because it replays the
named module and assumes its imports; naming every module, or `lake check`,
reaches `bogus`. -/
theorem importedBoom : False := bogus
