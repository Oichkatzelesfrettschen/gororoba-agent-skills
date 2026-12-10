# QEMU headless control surfaces

Read only for graphical inspection, UI input, QMP/HMP control, or remote-view
selection. Commands reflect QEMU 11.1 documentation; probe the installed binary
because command availability is build- and version-dependent.

## Display semantics

`-display none` suppresses host video output while the guest retains its
emulated graphics card. It leaves serial and monitor routing unchanged. This is
the normal graphical-guest, no-window mode.

`-nographic` disables graphical output and redirects the emulated serial port to
the terminal, multiplexed with the monitor unless explicitly redirected. It is
appropriate for a serial console, not a synonym for every headless run.

`-vga none` or omitting a display device changes guest hardware. Do not use it
merely to hide a window.

VNC exports the guest framebuffer and input. Prefer a Unix socket:

```sh
-display none -vnc unix:RUN/vnc.sock
```

If a client requires TCP, bind loopback explicitly. QEMU display `:9` maps to
TCP port 5909:

```sh
-display none -vnc 127.0.0.1:9,password=on
```

Configure the password through a secret or control channel. Bare `:9` can bind
all interfaces. Password-only VNC does not encrypt the session; use TLS/SASL or
an authenticated tunnel outside loopback.

## QMP client

QMP sends a greeting immediately after connection and initially accepts only
`qmp_capabilities`. Commands and events are JSON objects separated by CRLF. A
client must correlate replies by `id` because events can arrive between request
and response.

Use the bundled dependency-free client; `QMP` names it relative to this skill's
directory, wherever the CLI loaded the skill from:

```sh
PYTHON=${PYTHON:-python3}
QMP=scripts/qmp_control.py
"$PYTHON" "$QMP" --socket RUN/qmp.sock execute query-status
"$PYTHON" "$QMP" --socket RUN/qmp.sock execute query-block
"$PYTHON" "$QMP" --socket RUN/qmp.sock hmp 'info registers'
"$PYTHON" "$QMP" --socket RUN/qmp.sock screendump RUN/screen.png --format png
```

The script prints one JSON response and any observed events. An `error` reply,
invalid greeting, unready socket, timeout, or disconnect exits nonzero.

## Keyboard input

QMP `input-send-event` is preferable to HMP `sendkey` for automation. Send key
down events in order, then key up events in reverse order. QEMU qcodes describe
positions such as `ctrl`, `alt`, `esc`, `ret`, `spc`, `delete`, and `a`.

```sh
"$PYTHON" "$QMP" --socket RUN/qmp.sock key ctrl esc
"$PYTHON" "$QMP" --socket RUN/qmp.sock key alt f4 --hold-ms 80
```

`key` treats every supplied qcode as one chord. Use `type` for paced US-layout
text through one persistent QMP connection:

```sh
"$PYTHON" "$QMP" --socket RUN/qmp.sock type 'echo ready' --append-enter
"$PYTHON" "$QMP" --socket RUN/qmp.sock type 'path with spaces' \
  --hold-ms 50 --inter-key-ms 120
```

`type` preflights the entire string and refuses unsupported characters before
sending input. Its success receipt reports the character count and timing, not
guest consumption. Confirm the guest keyboard layout, then prove the result
with a framebuffer, guest marker, or another explicit readiness predicate.

Key delivery does not prove that the guest consumed the input. Capture before
and after and inspect the transition. Keyboard layouts affect typed characters;
prefer scancodes/qcodes and guest-side automation for long text.

## Pointer input

Add an absolute pointing device when stable coordinates matter, for example
`-device usb-tablet` when the selected machine exposes USB. Then send normalized
absolute coordinates in QEMU's 0..32767 range:

```sh
"$PYTHON" "$QMP" --socket RUN/qmp.sock pointer --x 12000 --y 20000
"$PYTHON" "$QMP" --socket RUN/qmp.sock pointer --x 12000 --y 20000 --click left
```

Coordinates depend on the active resolution and guest scaling. Inspect a fresh
frame before clicking. Prefer keyboard navigation when the target can move or
when an unexpected modal dialog would make a click unsafe.

## Framebuffer capture and inspection

QMP `screendump` writes PPM by default and supports PNG when QEMU has the
required display support. The path is resolved by the QEMU process, not the
client, so use an absolute path or a path relative to QEMU's working directory.

```sh
"$PYTHON" "$QMP" --socket RUN/qmp.sock screendump /absolute/run/screen.ppm
magick /absolute/run/screen.ppm /absolute/run/screen.png
```

Inspect the image with the available image-viewing capability. Preserve at
least the first stable frame, each decision-bearing frame, the post-input frame,
and the terminal frame. Hashes differing proves pixels changed, not that the
intended state was reached; visual classification remains required.

For repeated observation, poll boundedly until one explicit predicate holds:
QMP run state changes, a known pixel region changes, OCR text appears, a guest
marker arrives, serial reaches a named boundary, or timeout expires. Do not
declare readiness because a capture file exists.

Use `watch-screen` when exact whole-frame change or stability is the useful
bounded predicate:

```sh
"$PYTHON" "$QMP" --socket RUN/qmp.sock watch-screen RUN/screen.png \
  --format png --until changed --max-wait-ms 5000
"$PYTHON" "$QMP" --socket RUN/qmp.sock watch-screen RUN/stable.png \
  --format png --until stable --stable-samples 3 --interval-ms 250
```

Without `--baseline-sha256`, the first changed-mode capture becomes the
baseline. Supply a retained frame hash to let the first capture satisfy the
predicate. The receipt reports hashes, capture count, and elapsed time. Pixel
change proves only change, and exact stability can be defeated by a blinking
cursor; inspect the terminal image or use OCR or a guest marker for semantic
success.

## HMP and VNC fallback

HMP remains useful for one-off diagnostics:

```sh
printf 'info status\nscreendump /absolute/run/screen.ppm\n' |
  timeout 5s socat - UNIX-CONNECT:RUN/hmp.sock
```

HMP is line-oriented and emits terminal editing sequences; do not parse it as a
stable machine API. Bound one-shot clients because the server keeps the socket
open after a command.

Use `vncdotool` when continuous framebuffer updates or client-side input is
more practical than capture/action loops. Keep the endpoint local, capture the
initial screen before input, and retain the exact client command. A VNC client
success establishes only transport connectivity.
