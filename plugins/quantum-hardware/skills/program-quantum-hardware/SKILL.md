---
name: program-quantum-hardware
description: Price, dry-run, approve, submit, collect, reconcile, recover and analyze quantum hardware and emulator jobs on four providers - IBM Quantum Heron r2 (ibm_fez, ibm_kingston, ibm_marrakesh; live_run.py, approved_run.sh; circuits of 16 or more qubits), IQM Resonance (Garnet, garnet:mock, Emerald, Sirius; iqm_jobs.py, timeslots; a gate-model circuit on a second vendor's chip), Quandela Belenos photonics (qpu:belenos, sim:belenos, sim:slos, sim:sampling, qpu:ascella; qd_platform.py, Perceval; linear optics, mesh, HOM, a photonic encoding of a matrix or hypercomplex block) and Quantum Inspire Tuna-17 (backend type 7, QX twin type 1; qi_platform.py, qi_platform_wave.py; free hardware up to 17 qubits, raw per-shot records). Use for any job, case, price, credit, quota, queue or status read, calibration, readout, device or result on one of these machines, or to choose a machine for a circuit; it routes to the vendor procedure, which holds the hard gates.
---

# Program quantum hardware

Each machine has its own procedure, and each procedure owns its hard gates, approval rule and spend ceiling. Once a
row below matches, read that procedure in full, its hard gates included, before any step on that machine, a
read-only status, credit or queue read included; these routing notes carry no gate of their own.

| Machine or question | Procedure |
|---|---|
| IBM Quantum Heron r2 (ibm_fez, ibm_kingston, ibm_marrakesh); a circuit of 16 or more qubits; an IBM device, calibration or readout question | [ibm-heron/PROCEDURE.md](ibm-heron/PROCEDURE.md) |
| IQM Resonance: Garnet (20 qubits) and its free twin garnet:mock, Emerald, Sirius; a gate-model circuit on a second vendor's chip | [iqm-garnet/PROCEDURE.md](iqm-garnet/PROCEDURE.md) |
| Quandela Belenos and Ascella photonics (qpu:belenos, sim:belenos, sim:slos, sim:sampling, qpu:ascella); linear optics, mesh, source, detector or HOM physics | [quandela-belenos/PROCEDURE.md](quandela-belenos/PROCEDURE.md) |
| Quantum Inspire Tuna-17 (backend type 7) and its QX emulator twin (type 1); free superconducting hardware up to 17 qubits; raw per-shot records | [quantum-inspire-tuna17/PROCEDURE.md](quantum-inspire-tuna17/PROCEDURE.md) |

To choose a machine for a circuit, read the routing table of gororoba-quantum `docs/notes/machine-routing.md`, which
names the substrate for each question class; the IBM procedure opens with a summary of it.

Each procedure lives in its own directory: a path in it that begins `references/` is relative to that directory, and
the optional `references/local.md`, `references/incidents.md` and `references/outcomes.md` there, when present, hold
that machine's setup facts, edge cases and dated outcomes. Running a procedure needs a clone of the public repository
gororoba-quantum, whose scripts each procedure drives. A read tool named `iqm_*`, `qi_*` or `qd_*` comes from that
repository's MCP server for the provider (`scripts/iqm_mcp_server.py`, `scripts/qi_mcp_server.py`,
`scripts/qd_mcp_server.py`), registered in your client (`claude mcp add --scope user NAME -e TOKEN_VAR=PATH -- PYTHON SCRIPT`, with the
token-file variable the server's header names).
