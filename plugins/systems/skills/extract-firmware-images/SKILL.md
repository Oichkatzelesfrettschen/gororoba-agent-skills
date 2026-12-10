---
name: extract-firmware-images
description: Read-only firmware and image analysis for ROMs, disk images, flash dumps, memory images, and unknown blobs through carving, structure parsing, registry inspection, recovery, pattern search, and binary comparison. It identifies contents, version changes, strings, keys, and tables. Use when identifying, unpacking, searching or comparing a firmware image, ROM, dump or unknown blob.
---

# Extract Firmware Images

## Operating rule

Read before writing. Extraction is a read-only operation on a copy:
work from a hashed duplicate of the image, never the original and
never the live chip. Writing firmware back to a device can brick it
permanently, so a write is a separate, explicitly authorized step with
a verified known-good image and a recovery path -- not part of
analysis.

## Order of work

1. **Hash and describe first.** Record the image's size and hash
   before touching it, so every later claim refers to a known blob.
   Note where it came from: a chip read, a vendor update package, a
   dump from a running system.
2. **Identify structure before extracting.** An entropy and signature
   scan (or, on a host with no scanner, `file` and a search for the
   format's magic bytes, such as `grep -abo hsqs` for SquashFS) says whether the image holds compressed regions, an embedded
   filesystem, a known firmware container, or raw code. This decides
   which specialized parser applies and stops a generic carve from
   producing thousands of false fragments.
3. **Use the specific parser when the format is known.** A UEFI image,
   a router filesystem, a management-engine region, or a GPU option
   ROM each has a parser that reproduces the real file boundaries;
   generic carving is the fallback for unknown or damaged layouts,
   not the first move.
4. **Extract into a fresh directory per attempt**, so a second tool's
   output never mixes with the first's, and both stay comparable.
   Treat the image as hostile: extract without root, so no device
   node is created; list a container before extracting it
   (`unsquashfs -ll`, `msiextract -l`) and refuse a member whose own
   path is absolute or holds `..`; record a symbolic link whose target
   leaves the directory and never follow or write through it, since a
   benign router image holds such links (into `/tmp` and `/proc`); bound
   recursion with `unblob -d N`, since `binwalk -M` has no depth flag;
   and bound total output with a size-limited scratch mount (a mount needs privilege: ask
   for it, or use a quota-limited directory), since no extractor has a size cap and `ulimit -f` caps one file only.
5. **Search the extracted tree, then the raw image.** Extracted files
   give filenames and structure; the raw image still holds anything
   the extractor missed, so a byte-pattern scan over the original
   catches strings, certificates, and tables in unparsed regions.
6. **Diff against a reference** when one exists -- a prior version, a
   vendor original, a sibling device. A structural diff that
   understands archives and binaries reports what actually changed
   rather than "the bytes differ".

## What the results mean

An extracted file proves the bytes exist in the image; it does not
prove the device runs them. A region may be an unused backup slot, a
staging area for an update that never applied, or a vendor blob the
board's straps disable. Claims about behavior need the running system
or the code path, and route through the root-cause and claim-checking
disciplines.

## Handling secrets

Firmware images routinely carry private keys, hardcoded credentials,
Wi-Fi PSKs, and customer data. Anything found stays in the local
analysis directory: it is not pasted into reports, commits, issue
trackers, or messages. A finding names the file, offset, and kind of
secret -- never the secret's value. If the image belongs to someone
else, the discovery goes to them through their disclosure channel, once the operator has
approved that message.

## Tool selection

`references/tool-inventory.md` lists every extraction, parsing, and
forensic tool this skill draws on with its real launcher name and
purpose. Reach for structural search and disassembly through the
`analyze-source-code` skill once the target file is extracted, and for
reading a chip directly through `test-hardware-safely`, which owns the
hazard gates for touching live hardware.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
