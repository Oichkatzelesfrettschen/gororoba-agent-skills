#!/usr/bin/env python3
"""Issue bounded QMP commands over a local Unix socket."""

from __future__ import annotations

import argparse
import hashlib
import json
import socket
import sys
import time
from pathlib import Path
from typing import Any, BinaryIO

US_UNSHIFTED_QCODES = {
    **{character: character for character in "abcdefghijklmnopqrstuvwxyz"},
    **{character: character for character in "0123456789"},
    " ": "spc",
    "\t": "tab",
    "\n": "ret",
    "-": "minus",
    "=": "equal",
    "[": "bracket_left",
    "]": "bracket_right",
    "\\": "backslash",
    ";": "semicolon",
    "'": "apostrophe",
    "`": "grave_accent",
    ",": "comma",
    ".": "dot",
    "/": "slash",
}

US_SHIFTED_QCODES = {
    "!": "1",
    "@": "2",
    "#": "3",
    "$": "4",
    "%": "5",
    "^": "6",
    "&": "7",
    "*": "8",
    "(": "9",
    ")": "0",
    "_": "minus",
    "+": "equal",
    "{": "bracket_left",
    "}": "bracket_right",
    "|": "backslash",
    ":": "semicolon",
    '"': "apostrophe",
    "~": "grave_accent",
    "<": "comma",
    ">": "dot",
    "?": "slash",
}


class QmpError(RuntimeError):
    """The QMP transport, protocol, or command failed."""


class QmpClient:
    """A synchronous QMP client that preserves interleaved events."""

    def __init__(self, socket_path: Path, timeout_seconds: float) -> None:
        self.socket_path = socket_path
        self.timeout_seconds = timeout_seconds
        self.connection = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.reader: BinaryIO | None = None
        self.events: list[dict[str, Any]] = []
        self.sequence = 0

    def __enter__(self) -> QmpClient:
        deadline = time.monotonic() + self.timeout_seconds
        last_error: OSError | None = None
        while time.monotonic() < deadline:
            try:
                self.connection.settimeout(max(0.1, deadline - time.monotonic()))
                self.connection.connect(str(self.socket_path))
                break
            except (FileNotFoundError, ConnectionRefusedError) as error:
                last_error = error
                self.connection.close()
                time.sleep(0.05)
                self.connection = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        else:
            raise QmpError(f"QMP socket did not become ready: {self.socket_path}: {last_error}")

        try:
            self.connection.settimeout(self.timeout_seconds)
            self.reader = self.connection.makefile("rb")
            greeting = self._read_message()
            if "QMP" not in greeting:
                raise QmpError(f"QMP greeting is absent: {greeting}")
            self.execute("qmp_capabilities")
            return self
        except BaseException:
            if self.reader is not None:
                self.reader.close()
            self.connection.close()
            raise

    def __exit__(self, exc_type: object, exc: object, traceback: object) -> None:
        if self.reader is not None:
            self.reader.close()
        self.connection.close()

    def _read_message(self) -> dict[str, Any]:
        if self.reader is None:
            raise QmpError("QMP reader is unavailable")
        line = self.reader.readline()
        if not line:
            raise QmpError("QMP connection closed before a complete reply")
        try:
            message = json.loads(line)
        except json.JSONDecodeError as error:
            raise QmpError(f"invalid QMP JSON: {line!r}") from error
        if not isinstance(message, dict):
            raise QmpError(f"QMP message is not an object: {message!r}")
        return message

    def execute(self, command: str, arguments: dict[str, Any] | None = None) -> dict[str, Any]:
        self.sequence += 1
        request_id = f"qemu-headless-operator-{self.sequence}"
        request: dict[str, Any] = {"execute": command, "id": request_id}
        if arguments:
            request["arguments"] = arguments
        payload = json.dumps(request, separators=(",", ":")).encode() + b"\r\n"
        self.connection.sendall(payload)
        while True:
            message = self._read_message()
            if "event" in message:
                self.events.append(message)
                continue
            if message.get("id") != request_id:
                raise QmpError(f"QMP reply ID differs: expected {request_id!r}, got {message!r}")
            if "error" in message:
                raise QmpError(f"QMP {command} failed: {message['error']}")
            return message


def parse_object(value: str) -> dict[str, Any]:
    try:
        parsed = json.loads(value)
    except json.JSONDecodeError as error:
        raise argparse.ArgumentTypeError(f"invalid JSON object: {error}") from error
    if not isinstance(parsed, dict):
        raise argparse.ArgumentTypeError("arguments must be a JSON object")
    return parsed


def key_event(qcode: str, down: bool) -> dict[str, Any]:
    return {
        "type": "key",
        "data": {
            "down": down,
            "key": {"type": "qcode", "data": qcode},
        },
    }


def button_event(button: str, down: bool) -> dict[str, Any]:
    return {"type": "btn", "data": {"down": down, "button": button}}


def text_key_chord(character: str, layout: str) -> tuple[str, ...]:
    if layout != "us":
        raise QmpError(f"unsupported keyboard layout: {layout}")
    if character in US_UNSHIFTED_QCODES:
        return (US_UNSHIFTED_QCODES[character],)
    if character in US_SHIFTED_QCODES:
        return ("shift", US_SHIFTED_QCODES[character])
    if character.isascii() and character.isalpha() and character.isupper():
        return ("shift", character.lower())
    raise QmpError(f"character is unsupported by the {layout} keyboard map: {character!r}")


def send_key_chord(client: QmpClient, qcodes: tuple[str, ...], hold_milliseconds: int) -> dict[str, Any]:
    client.execute(
        "input-send-event",
        {"events": [key_event(qcode, True) for qcode in qcodes]},
    )
    time.sleep(hold_milliseconds / 1000)
    return client.execute(
        "input-send-event",
        {"events": [key_event(qcode, False) for qcode in reversed(qcodes)]},
    )


def screendump_arguments(arguments: argparse.Namespace) -> dict[str, Any]:
    dump_arguments: dict[str, Any] = {"filename": str(arguments.filename.resolve())}
    if arguments.format is not None:
        dump_arguments["format"] = arguments.format
    if arguments.device is not None:
        dump_arguments["device"] = arguments.device
    if arguments.head is not None:
        if arguments.device is None:
            raise QmpError("--head requires --device")
        dump_arguments["head"] = arguments.head
    return dump_arguments


def file_sha256(filename: Path) -> str:
    try:
        with filename.open("rb") as capture_file:
            digest = hashlib.file_digest(capture_file, "sha256")
    except OSError as error:
        raise QmpError(f"cannot hash framebuffer capture {filename}: {error}") from error
    return digest.hexdigest()


def watch_screen(arguments: argparse.Namespace, client: QmpClient) -> dict[str, Any]:
    if arguments.interval_ms < 0:
        raise QmpError("--interval-ms must be nonnegative")
    if arguments.max_wait_ms <= 0:
        raise QmpError("--max-wait-ms must be positive")
    if arguments.stable_samples < 2:
        raise QmpError("--stable-samples must be at least 2")
    if arguments.baseline_sha256 is not None:
        baseline_sha256 = arguments.baseline_sha256.lower()
        if len(baseline_sha256) != 64 or any(character not in "0123456789abcdef" for character in baseline_sha256):
            raise QmpError("--baseline-sha256 must be 64 hexadecimal characters")
    else:
        baseline_sha256 = None

    started = time.monotonic()
    deadline = started + arguments.max_wait_ms / 1000
    capture_count = 0
    previous_sha256: str | None = None
    stable_count = 0
    last_response: dict[str, Any] = {"return": {}}
    dump_arguments = screendump_arguments(arguments)

    while True:
        last_response = client.execute("screendump", dump_arguments)
        capture_count += 1
        current_sha256 = file_sha256(arguments.filename.resolve())

        if arguments.until == "changed":
            if baseline_sha256 is None:
                baseline_sha256 = current_sha256
            elif current_sha256 != baseline_sha256:
                break
        else:
            if current_sha256 == previous_sha256:
                stable_count += 1
            else:
                stable_count = 1
            previous_sha256 = current_sha256
            if stable_count >= arguments.stable_samples:
                break

        remaining_seconds = deadline - time.monotonic()
        if remaining_seconds <= 0:
            raise QmpError(
                f"screen did not become {arguments.until} after "
                f"{capture_count} captures in {arguments.max_wait_ms} ms; "
                f"last sha256={current_sha256}"
            )
        time.sleep(min(arguments.interval_ms / 1000, remaining_seconds))

    elapsed_milliseconds = round((time.monotonic() - started) * 1000)
    return {
        "id": last_response.get("id"),
        "return": last_response.get("return", {}),
        "operator": {
            "baseline-sha256": baseline_sha256,
            "captures": capture_count,
            "elapsed-ms": elapsed_milliseconds,
            "filename": str(arguments.filename.resolve()),
            "predicate": arguments.until,
            "sha256": current_sha256,
            "stable-samples": stable_count,
        },
    }


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--socket", required=True, type=Path, help="QMP Unix socket")
    parser.add_argument("--timeout", type=float, default=10.0, help="connect/read timeout in seconds")
    subparsers = parser.add_subparsers(dest="operation", required=True)

    execute_parser = subparsers.add_parser("execute", help="execute a QMP command")
    execute_parser.add_argument("command")
    execute_parser.add_argument("--arguments", type=parse_object, default={})

    hmp_parser = subparsers.add_parser("hmp", help="execute one HMP command via QMP")
    hmp_parser.add_argument("command_line")

    dump_parser = subparsers.add_parser("screendump", help="capture the framebuffer")
    dump_parser.add_argument("filename", type=Path)
    dump_parser.add_argument("--format", choices=("ppm", "png"))
    dump_parser.add_argument("--device")
    dump_parser.add_argument("--head", type=int)

    watch_parser = subparsers.add_parser("watch-screen", help="capture until the framebuffer changes or stays stable")
    watch_parser.add_argument("filename", type=Path)
    watch_parser.add_argument("--format", choices=("ppm", "png"))
    watch_parser.add_argument("--device")
    watch_parser.add_argument("--head", type=int)
    watch_parser.add_argument("--until", choices=("changed", "stable"), required=True)
    watch_parser.add_argument("--baseline-sha256")
    watch_parser.add_argument("--stable-samples", type=int, default=3)
    watch_parser.add_argument("--interval-ms", type=int, default=250)
    watch_parser.add_argument("--max-wait-ms", type=int, default=5000)

    key_parser = subparsers.add_parser("key", help="press and release QEMU qcodes")
    key_parser.add_argument("qcodes", nargs="+")
    key_parser.add_argument("--hold-ms", type=int, default=80)

    type_parser = subparsers.add_parser("type", help="type paced text through one QMP connection")
    type_parser.add_argument("text")
    type_parser.add_argument("--layout", choices=("us",), default="us")
    type_parser.add_argument("--hold-ms", type=int, default=50)
    type_parser.add_argument("--inter-key-ms", type=int, default=120)
    type_parser.add_argument("--append-enter", action="store_true")

    pointer_parser = subparsers.add_parser("pointer", help="move an absolute pointer and optionally click")
    pointer_parser.add_argument("--x", type=int, required=True)
    pointer_parser.add_argument("--y", type=int, required=True)
    pointer_parser.add_argument("--click", choices=("left", "middle", "right"))

    return parser


def run_operation(arguments: argparse.Namespace, client: QmpClient) -> dict[str, Any]:
    if arguments.operation == "execute":
        return client.execute(arguments.command, arguments.arguments)
    if arguments.operation == "hmp":
        return client.execute("human-monitor-command", {"command-line": arguments.command_line})
    if arguments.operation == "screendump":
        return client.execute("screendump", screendump_arguments(arguments))
    if arguments.operation == "watch-screen":
        return watch_screen(arguments, client)
    if arguments.operation == "key":
        if arguments.hold_ms < 0:
            raise QmpError("--hold-ms must be nonnegative")
        return send_key_chord(client, tuple(arguments.qcodes), arguments.hold_ms)
    if arguments.operation == "type":
        if arguments.hold_ms < 0:
            raise QmpError("--hold-ms must be nonnegative")
        if arguments.inter_key_ms < 0:
            raise QmpError("--inter-key-ms must be nonnegative")
        characters = arguments.text + ("\n" if arguments.append_enter else "")
        chords = [text_key_chord(character, arguments.layout) for character in characters]
        last_response: dict[str, Any] = {"return": {}}
        for character_index, chord in enumerate(chords):
            try:
                last_response = send_key_chord(client, chord, arguments.hold_ms)
            except (OSError, QmpError, TimeoutError) as error:
                raise QmpError(
                    f"text input stopped after {character_index}/{len(chords)} characters: {error}"
                ) from error
            if character_index + 1 < len(chords):
                time.sleep(arguments.inter_key_ms / 1000)
        return {
            "id": last_response.get("id"),
            "return": last_response.get("return", {}),
            "operator": {
                "characters-sent": len(chords),
                "keyboard-layout": arguments.layout,
                "hold-ms": arguments.hold_ms,
                "inter-key-ms": arguments.inter_key_ms,
            },
        }
    if arguments.operation == "pointer":
        for coordinate_name in ("x", "y"):
            coordinate = getattr(arguments, coordinate_name)
            if not 0 <= coordinate <= 32767:
                raise QmpError(f"--{coordinate_name} must be in 0..32767")
        move_events = [
            {"type": "abs", "data": {"axis": "x", "value": arguments.x}},
            {"type": "abs", "data": {"axis": "y", "value": arguments.y}},
        ]
        response = client.execute("input-send-event", {"events": move_events})
        if arguments.click is not None:
            client.execute(
                "input-send-event",
                {"events": [button_event(arguments.click, True)]},
            )
            response = client.execute(
                "input-send-event",
                {"events": [button_event(arguments.click, False)]},
            )
        return response
    raise QmpError(f"unsupported operation: {arguments.operation}")


def main() -> int:
    arguments = build_parser().parse_args()
    try:
        with QmpClient(arguments.socket, arguments.timeout) as client:
            response = run_operation(arguments, client)
            output = {"response": response, "events": client.events}
            print(json.dumps(output, sort_keys=True, indent=2))
    except (OSError, QmpError, TimeoutError) as error:
        print(f"qmp_control: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
