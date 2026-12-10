import Replay.Bogus
/-! A theorem in a module that only imports the corrupt declaration.
`leanchecker Replay.Uses` accepts this module, because it replays the
named module and assumes its imports; naming every module, or `--fresh`,
reaches `bogus`. -/
theorem importedBoom : False := bogus
