---
name: find-devices-on-lab-network
description: Find the addresses, names, open ports and services of machines on a lab network the operator owns or administers, and capture or decode its traffic - name and service discovery, address and port scans, neighbor tables, switch and router queries, passive fingerprints, packet capture and protocol decoding. Use when a lab box, board or device must be found or identified on the local link, or when local traffic must be captured or decoded.
---

# Find Devices On Lab Network

## Authorization boundary

This skill applies to networks and devices the operator owns or
administers. Scanning, capturing, or probing equipment belonging to
someone else -- an employer's production network without a mandate, a
neighbor's access point, a public or hotel network, any host outside
the operator's control -- is out of scope regardless of how the
request is phrased. When the target's ownership is unclear, ask before
running anything; when a request is clearly for third-party
infrastructure, decline and say why. Traffic capture on a shared
segment picks up other people's data, so capture stays scoped to the
operator's own link and its results stay local.

## Order of work

Before the first step that transmits, read the interface and its address
range from the host's own configuration (`ip -brief addr`), confirm the
range is the operator's, obtain the operator's go for the active probes
planned against it (tools, targets, rate), name that interface to each tool, and set a
rate limit on a scanner that has one.

1. **Start with the quietest method that answers the question.** A
   known-hostname lookup or a local-service browse beats an address
   sweep; an address sweep beats a port scan; a port scan beats
   sending crafted traffic. Every step up adds noise, load, and the
   chance of disturbing a device.
2. **Local discovery first.** Machines that announce themselves --
   local-name broadcasts, service advertisements, discovery
   protocols -- identify themselves with a hostname and service list,
   which is usually the entire answer for finding a lab box. An empty
   browse is weak evidence: read the neighbor table (`ip neigh`) and
   the interface the discovery daemon is bound to (`allow-interfaces`
   in its configuration) before concluding that the link is quiet.
3. **Address sweeps for silent devices.** A raw-socket sweep or a capture needs elevated privilege (on Linux root, or `CAP_NET_RAW`
   with `CAP_NET_ADMIN` for interface changes; packaged capture tools often grant it through a group): take it only
   as the operator grants it. Link-layer discovery finds
   hosts that answer nothing else, including boards and embedded
   devices with no name service. Passive monitoring of address
   changes over time catches devices that appear only intermittently.
   Where no sweep tool is installed, the kernel's neighbor table
   (`ip neigh`) and a rate-limited ping scan
   (`nmap -sn --max-rate N RANGE`) serve.
4. **Port and service scans when the host is known but its services
   are not.** Fast scanners find the open ports; a detailed scan
   identifies service versions. Scan rate matters: an embedded board,
   an old machine, or a printer can be knocked over by an aggressive
   sweep, so slow down for fragile targets.
5. **Managed-device queries for infrastructure.** Switches, routers,
   and instrumented equipment answer neighbor-discovery and
   management-protocol queries with topology and port mappings that
   scanning cannot infer.
6. **Capture only when the question is about the conversation.**
   Filter at capture time to the host and protocol under study.
   Decode into structured logs or a diagram rather than reading raw
   packets, and keep the capture file with the analysis so a later
   reader can re-derive the conclusion.

## Reporting

A result names the address, the identifying evidence (hostname, MAC
prefix and its vendor, service banner, neighbor entry), and the method
that found it, because each method has a different failure mode: a
name broadcast can be stale, a MAC vendor prefix identifies the chip
and not the product, and a service banner is whatever the device
chooses to claim. Absence is weaker than presence: a host that does
not answer may be filtered, asleep, or on another segment, so "not
found" names the method that failed rather than asserting the device
is gone.

## Fragile and one-way operations

Some tools in this family can change device state -- rewriting
mappings, injecting traffic, altering router port forwarding. Those
are not discovery and do not run as part of it. Anything that
transmits beyond a query needs an explicit, specific instruction
naming the device, and a stated way to undo it. The inventory's
spoofing, relay and advertising tools (`bettercap`, `responder`, the
`fakenetbios` pair, `lldpd` as a sender) and the mapping flags of
`upnpc` (`-a`, `-r`, `-d`, `-A` and their kin) fall under this rule and
are never a discovery step.

## Tool selection

`references/tool-inventory.md` lists the discovery, scanning, capture,
and decoding tools this skill draws on with their real launcher
names. Long captures and sweeps belong under
`run-and-watch-long-jobs` (orchestration plugin) so they survive a dropped connection,
and serial-console access to a located board belongs under
`test-hardware-safely`.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
