---
name: rotate-service-logs
description: Rotate the active log of one systemd system service by hand. Use when a unit has no logrotate rule, its log has grown and the service reopens its log on SIGHUP.
---

# Rotate service logs

Rotate the active log of one systemd system service by hand when its unit carries no logrotate rule. The procedure
applies only to a service whose documentation states that it reopens its log file on `SIGHUP`; for any other
service, stop and use the service's own reload command.

## Order of work

1. Read the log directory names with `systemctl show --value -p LogsDirectory UNIT`. Each name is relative to
   `/var/log/`; drop everything from the first `:` onward. When the value is empty, stop: the unit declares no log directory.
2. As root, list the open handles with `lsof -x l +D /var/log/NAME` and note the file held open by the PID that
   `systemctl show --value -p MainPID UNIT` prints.
3. Rename that active file: `ROTATED=FILE.$(date -u +%Y%m%dT%H%M%SZ)`, then `mv --update=none-fail FILE "$ROTATED"`.
   The rename keeps the open handle, so the service continues to write to the renamed file.
4. Send the reopen signal to the main process alone: `systemctl kill --kill-whom=main -s SIGHUP UNIT`.
5. Wait for a new file at the original path. This procedure accepts at most 30 seconds
   ([limits](references/limits.md)); a service that reopens on its next write needs one log line to trigger it.
6. On a failure, and only while the original path is still absent, move the file back with
   `mv --update=none-fail "$ROTATED" FILE` and report the unit state from `systemctl status UNIT`.

## Rules

- Compress the renamed file with `zstd --rm "$ROTATED"` only after the new file exists and `lsof` shows no handle on the
  renamed one.
- Never truncate a log in place while the service holds it open.
