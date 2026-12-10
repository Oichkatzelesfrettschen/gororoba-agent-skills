# Tool inventory: platform inspection, buses, consoles, host audit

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
| acpica | `acpidump`, `iasl` | ACPI table dump, disassembly, and validation tooling |
| aide | `aide` | File-integrity database for detecting host drift across long probe sessions |
| amdvbflash,atiflash | (avoid; use read-only flashrom or flashprog) | Vendor flashers; avoid unless a recovery-backed write policy exists |
| arch-audit | `arch-audit` | Arch package vulnerability scanner for host drift triage |
| audit | `auditctl`, `aureport`, `ausearch` | Linux audit framework tooling for permission, exec, and file-access evidence |
| avrdude | `avrdude` | Microcontroller programmer for AVR-class firmware extraction and programming |
| bochs | `bochs` | Full-system x86 emulator for legacy platform experiments |
| chipsec | `chipsec-main`, `chipsec-util` | Platform firmware and chipset security analysis framework |
| chkrootkit | `chkrootkit` | Scans systems for known rootkit indicators |
| coreutils | `sort`, `stat`, `timeout`, `wc` | Deterministic ordering, file status queries, bounded command runs, and line counts for evidence reduction |
| cpuid | `cpuid` | Decoded and raw CPUID leaf inspection for CPU feature exposure |
| cpuid2cpuflags | `cpuid2cpuflags` | Translates CPU feature exposure into compiler or package flag summaries |
| dmidecode | `dmidecode` | Inventories DMI and SMBIOS platform information |
| flashprog | `flashprog` | Maintained flashrom fork for flash-chip probing and ROM dumps |
| flashrom | `flashrom` | Reads and writes flash firmware; prefer read-only operation |
| flashrom,flashprog | `flashprog` | Treat flashprog as the maintained fork while keeping flashrom compatibility for scripts and docs |
| hdparm | `hdparm` | SATA identity and low-level block-device feature inspection |
| hwinfo | `hwinfo` | Detailed hardware inventory with modalias, driver, and bus metadata |
| i2c-tools | `i2cdetect`, `i2cdump`, `i2cget`, `i2cset` | I2C bus listing and cautious device register inspection |
| inxi | `inxi` | Concise system inventory snapshots for reproducible host reports |
| libftdi | `ftdi_eeprom` | FTDI EEPROM and interface tooling for USB-to-bus adapters |
| lm_sensors | `sensors` | Sensor chip readings and raw thermal, voltage, and fan telemetry |
| lshw | `lshw` | Human-readable hardware tree across buses, storage, memory, network, and display |
| lynis | `lynis` | System security auditing and hardening assessment |
| minicom | `minicom` | Serial console client for board UARTs and device shells |
| msr-tools | `rdmsr`, `wrmsr` | Model-specific register tooling |
| msrtool | `msrtool` | Known-target and live MSR list/value inspection |
| nvflash | (avoid; use read-only ROM dump tools) | NVIDIA vendor flasher; risky without hardware recovery |
| nvme-cli | `nvme` | NVMe controller, namespace, SMART, log-page, and firmware inventory |
| openocd | `openocd` | JTAG and SWD debugging bridge for microcontrollers and board-level firmware work |
| osquery | `osqueryd`, `osqueryi` | SQL-based host inventory and security telemetry |
| pcileech | `pcileech` | PCIe memory and MMIO access for gated forensics |
| pciutils | `lspci`, `setpci` | PCI topology, config-space, device IDs, kernel bindings, and cautious config inspection |
| picocom | `picocom` | Minimal serial console client for UART logs and bootloader interaction |
| pulseview | `pulseview` | GUI protocol decoder and logic-analyzer viewer built on sigrok |
| pyftdi | (python-site-packages) | Python FTDI interface for SPI, I2C, JTAG-adjacent, and GPIO probes |
| rkhunter | `rkhunter` (mode 0700, root only) | Scans for rootkits and suspicious system changes |
| ser2net | `ser2net` | Expose serial ports over TCP for lab capture and remote observation |
| sha256sum | `sha256sum` | Content hashing for ROMs, traces, captures, and provenance manifests |
| sigrok-cli | `sigrok-cli` | Logic analyzer acquisition CLI for SPI, I2C, UART, and parallel-bus captures |
| smartmontools | `smartctl` | Drive SMART inventory and health scans |
| superiotool | `superiotool` | Super-I/O detection and register dump for legacy board exploration |
| tio | `tio` | Modern serial terminal for USB UART sessions |
| urjtag | `jtag` | JTAG boundary-scan and low-level board access toolkit |
| usbutils | `lsusb` | USB topology and descriptor inventory |
| x86info | `x86info` | x86 CPU, cache, MSR, and MTRR inspection helper |
