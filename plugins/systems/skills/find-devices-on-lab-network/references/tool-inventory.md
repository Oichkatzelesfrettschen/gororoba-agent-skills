# Tool inventory: discovery, capture, and traffic decoding

Each row is a package this skill draws on, named as Arch Linux packages it (other
distributions rename some); none is assumed installed, so check a launcher with
`command -v` before relying on it. The
`Runs as` column is the actual launcher name, which frequently
differs from the package name -- check this column before
concluding a tool is absent. A parenthesized `Runs as` cell is a note in place of a launcher, such as how the tool is
reached (a library, binding or plugin path to import or load, where its files live, how it is built), why the row
does not apply or the package is to be avoided, or `(unknown)` for a launcher not yet identified.

A row describes a package where it is installed, and the inventory spans more than one host: `command -v LAUNCHER` on
the current host decides presence, and a step that needs an absent launcher reports `not run` with the package name.

| Package | Runs as | Purpose |
|---|---|---|
| arp-scan | `arp-scan` | ARP-layer LAN discovery for local host enumeration |
| arpwatch | `arpwatch` | ARP change monitor for device appearance and MAC/IP drift over time |
| avahi | `avahi-browse` | mDNS and DNS-SD browser for local service discovery |
| bettercap | `bettercap` | Network protocol exploration for explicitly authorized environments |
| bettercap,responder | `bettercap`, `responder` | Protocol tools that alter LAN behavior; use only on owned lab networks with explicit active-test intent and prefer passive capture first |
| chopshop | `chopshop` | Protocol analysis and decoder framework for pcap-derived artifacts |
| fakenetbios | `fakenetbiosdgm`, `fakenetbiosns` | NetBIOS name query and daemon testing utilities |
| fping | `fping` | Fast ICMP sweep and reachability checks over owned lab subnets |
| gssdp | `gssdp-discover` | SSDP and UPnP discovery helper for local devices |
| lldpd | `lldpcli`, `lldpd` | LLDP and CDP neighbor discovery for switches and lab topology mapping |
| masscan | `masscan` | High-speed port scanner |
| masscan,rustscan | `masscan`, `rustscan` | Discovery scanners that are unsafe without explicit CIDR and rate controls; rate-limit and scope to owned ranges |
| mdns-scan | `mdns-scan` | mDNS enumeration helper complementary to avahi-browse |
| miniupnpc | `upnpc` | UPnP IGD query and exposure checks on owned routers |
| nbtscan | `nbtscan` | NetBIOS name-service scanner for Windows and Samba host discovery |
| net-snmp | `snmpwalk` | SNMP subtree query tool for managed devices and lab instrumentation |
| netdiscover | `netdiscover` | Active and passive ARP reconnaissance on local networks |
| netscanner | `netscanner` | Quick local discovery scanner |
| nmap | `nmap` | Network mapper for authorized host discovery, service inventory, and lab reconnaissance |
| p0f | `p0f` | Passive OS and stack fingerprinting from observed traffic |
| pcapxray | `pcapxray` | Visualizes packet captures as network diagrams with device and communication summaries |
| rustscan | `rustscan` | Fast port scanner wrapper commonly paired with nmap follow-up scans |
| tcpdump | `tcpdump` | Packet capture and protocol inspection CLI |
| wireshark-cli | `tshark`, `editcap`, `mergecap`, `capinfos` (dumpcap needs the wireshark group) | Packet capture, decode, and pcap transformation without GUI |
| wireshark-qt | `wireshark` | GUI packet analyzer for protocol archaeology and device behavior reconstruction |
| zeek | `zeek` | Network metadata extraction, protocol logs, and pcap-to-structured-evidence processing |
