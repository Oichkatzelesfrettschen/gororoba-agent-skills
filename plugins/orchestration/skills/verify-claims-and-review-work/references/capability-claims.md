# Advertised-capability claims (drivers, runtimes, APIs)

A capability claim -- "version V is implemented", "extension E is missing or
impossible", "lowering L makes feature F conformant" -- decomposes along a fixed
predicate set: advertised version, extension bit, feature bit, property limits,
command-path implementation, compiler lowering, hardware capability,
conformance evidence. Give each predicate one falsifier and check them in this
ladder order:

1. Source contract: version macros, feature and property population, extension
   and dispatch tables, entrypoints, state tracking.
2. Source intelligence: xref databases, structural search, history search (the
   `analyze-source-code` skill of the systems plugin).
3. Lowering chain: frontend gate, IR option, lowering pass, backend selection,
   runtime binding.
4. Runtime contract: loader-visible implementation, capability query output,
   the smallest targeted test that exercises the advertised semantic, logs,
   trace or packet decode.
5. Retained evidence: exact commit, build flags, loaded-library path, tool
   versions, transcript, output hashes, falsifier result.

Source presence alone never promotes a feature; stale documentation alone never
demotes one. The public surface is what a caller can query and what the runtime
can execute.
