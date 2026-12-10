# Tool inventory: container carving, firmware parsing, forensics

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
| binwalk | `binwalk` | Finds embedded files, compression, filesystems, and entropy structures |
| binwalk-v2 assumptions | `binwalk` | Arch packages modern binwalk behavior; verify binwalk --version and help output before using old v2 extraction flags |
| bulk_extractor | `bulk_extractor` | Feature extraction from disk, firmware, and memory images |
| chntpw | `chntpw` | Offline Windows registry hive inspection and editing |
| firmwalker | `firmwalker` | Searches extracted firmware for secrets, URLs, certificates, and configurations |
| firmware-mod-kit | (shell scripts under /usr/share/firmware-mod-kit) | Firmware image extraction and modification toolkit |
| foremost | `foremost` | File carving from raw dumps and firmware images |
| hivex | `hivexregedit`, `hivexsh` | Scriptable Windows registry hive parsing and editing suite |
| me_cleaner | `me_cleaner` | Analyzes and neutralizes Intel Management Engine firmware partitions |
| meanalyzer | `meanalyzer` | Intel Management Engine firmware analysis tool |
| mingw-w64-tools | `gendef`, `genidl`, `wrestool` | Windows resource, manifest, import, and version utilities for PE artifact inspection |
| msitools | `msiextract`, `wixl` | Extracts MSI packages and inspects WiX installer data |
| oletools | `olevba`, `oleid`, `msodde`, `mraptor` | OLE and Office document analysis for embedded macros, streams, and metadata |
| reglookup | `reglookup` | Windows registry hive forensic extraction and query tool |
| sleuthkit | `fls`, `icat`, `mmls`, `tsk_recover` | Filesystem forensics for firmware partitions, disk images, and recovered blobs |
| squashfs-tools | `mksquashfs`, `unsquashfs` | SquashFS extraction and reconstruction for router and embedded firmware images |
| ubi_reader | `ubireader_display_info`, `ubireader_extract_files` | UBI and UBIFS firmware image inspection and extraction |
| uefi-firmware-parser | `uefi-firmware-parser` | Parses BIOS, Intel ME, and UEFI firmware structures |
| uefitool | `uefitool`, `uefipatch`, `uefireplace` | GUI parser and extractor for UEFI firmware volumes and files |
| uefitool-cli | `uefiextract`, `uefifind`, `uefitool-ng` | Command-line UEFI extraction, replacement, and patch utilities |
| unblob | `unblob` | Extracts files from many container and firmware formats |
| volatility3 | `vol`, `volshell` | Memory forensics framework for VMware and raw memory dumps |
| yara | `yara` | Byte-pattern and signature matching for firmware and binary corpora |
