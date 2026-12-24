# Pitfalls and their incidents

Each rule names the record that taught it; the figures live in the cited homes. Paths are in gororoba-quantum.

| Pitfall | Mechanism and record |
|---|---|
| Job name over the service limit | HTTP 424 "value too long" (`docs/notes/quandela/strategy.md#2-platform-facts-that-shape-a-case`); the runner names `SERIES/job-NN` and refuses longer names |
| Payload version 1 | Perceval 1.3.1 builds a version-2 body only when the processor record carries `specs.commands`; the version-1 round trip drops an explicit empty mitigation list, so the job runs under the server default, and the fallback `sample_count` rejects `compilation_seed`; `payload_version_basis` restores the command set from a frozen record of the same worker |
| Default mitigation | omitting `mitigations` selects DetectorBalancing on the server (the platform record lost `default_mitigations`); counts are then Gaussian-perturbed corrected probabilities (`probs_to_sample_count`, an unseeded numpy generator), not detector records (`docs/notes/quandela/belenos-capabilities.md#mitigations-perceval-131-source`) |
| Client-side mitigation | with `known_mitigations` absent, Perceval runs a requested mitigation on the client and splits the job into sub-computations |
| CompilationAveraging seed | `starting_seed` omitted means `random.randint` (source `compilation_averaging.py`), a seed outside the QRNG rule |
| The designed path never reaches the chip | the compiled mesh changes all phases but the occupied column (`docs/notes/quandela/strategy.md#4-circuits-from-first-principles`, jobs 1d7160c1 and e5b74123) |
| A seed is a setting | the same circuit and seed return the same mesh; different seeds differ (`docs/notes/quandela/belenos-capabilities.md#1-chip`, row "Mesh determinism") |
| Source moves the mesh | a contrast between sources is confounded with the mesh (`docs/notes/quandela/belenos-capabilities.md#1-chip`, row "Mesh per source") |
| A cut job | a job stopped at the limit costs the seconds it ran and loses the iteration in progress; put the spare iteration last (`docs/runbooks/quandela-credit-optimization.md#pitfalls-that-change-what-a-job-does`) |
| Coincidence cost | shots per sample grow steeply with photons (`docs/notes/quandela/belenos-capabilities.md#5-what-we-can-program`) |
| Queue time | `duration` counts from `start_time`; a packed job that waited reported only its run time |
| Binary presence saturates | a presence indicator at a count threshold hid a click amplification of one arm (`docs/notes/quandela/belenos-capabilities.md#1-chip`, row "Continuous click contrast"); compare raw clicks when every entry passes the threshold |
| A gate-less mechanism verdict | the 2026-11-28 off-cone jobs failed the routing-health gate, so "balancing falsified" and "episodes" were withdrawn (`docs/notes/quandela/belenos-capabilities.md#1-chip`) |
| Coupler check reads only the catalogue | a carried-architecture plan fixes the server's compile model and leaves the physical routing unchecked; read `compiled_couplers_checked` and the routing-health gate (PR 1038) |
| Surface drift | `qd_surface.py diff` exits 1 on a field-class or policy change, including mitigation lists and Explorer price, limit and lock (PR 1044) |
| Absent architecture | `specs.architecture` is intermittently absent (`docs/notes/quandela/belenos-capabilities.md#1-chip`, last row); `live_mesh` refuses, and a seeded case plans on the carried copy (PR 1038) |
| HOM below the floor | a two-photon visibility claim carries the `hom_warning` (`docs/notes/quandela/belenos-capabilities.md#1-chip`) |
| Simulator jobs need an approved case | a `sim:*` job uses no QPU seconds, runs at most 300 s, and is a provider job all the same; local SLOS needs no case |
| Zero-charge failures | an errored or canceled job can leave the usage report unchanged (`docs/runbooks/quandela-credit-optimization.md#the-billing-rule`) |
| Untrusted service data | `perceval.serialization.deserialize` evaluates parameter expressions through sympy and a deprecated branch calls `__import__`; the runner parses counts and meshes itself |
| Token in a body | the runner refuses a job body that contains the token |
| Version skew | the runner pins Perceval 1.3.1 while the server reports 1.3.0 (`docs/notes/quandela/belenos-capabilities.md#1-chip`) |
| One long iteration | it sets the credit ceiling that `plan` prints and saves only the start of the others; samples spread over equal iterations cost little time |
| Lost POST answer | phase `post_outcome_unknown` has no job id; `submit` refuses the directory, and `recover` accepts phase `posted` only; read the job list and report |
