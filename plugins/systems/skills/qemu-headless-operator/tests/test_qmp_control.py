#!/usr/bin/env python3
from __future__ import annotations

import argparse
import importlib.util
import string
import tempfile
import unittest
from pathlib import Path
from typing import Any
from unittest import mock

SCRIPT_PATH = Path(__file__).parents[1] / "scripts" / "qmp_control.py"
SPEC = importlib.util.spec_from_file_location("qmp_control", SCRIPT_PATH)
if SPEC is None or SPEC.loader is None:
    raise ImportError(f"cannot load {SCRIPT_PATH}")
qmp_control = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(qmp_control)


class FakeClient:
    def __init__(
        self,
        fail_on_call: int | None = None,
        screen_frames: list[bytes] | None = None,
    ) -> None:
        self.calls: list[tuple[str, dict[str, Any] | None]] = []
        self.fail_on_call = fail_on_call
        self.screen_frames = list(screen_frames or [])

    def execute(self, command: str, arguments: dict[str, Any] | None = None) -> dict[str, object]:
        self.calls.append((command, arguments))
        if self.fail_on_call == len(self.calls):
            raise qmp_control.QmpError("injected failure")
        if command == "screendump" and self.screen_frames:
            filename = Path(str((arguments or {})["filename"]))
            frame_index = min(len(self.calls) - 1, len(self.screen_frames) - 1)
            filename.write_bytes(self.screen_frames[frame_index])
        return {"id": f"test-{len(self.calls)}", "return": {}}

    def events(self, index: int) -> list[Any]:
        """The input events the call at INDEX sent; a call without arguments fails the test."""
        arguments = self.calls[index][1]
        if arguments is None:
            raise AssertionError(f"call {index} carried no arguments")
        return list(arguments["events"])


class QmpControlTextTests(unittest.TestCase):
    def parse(self, *arguments: str) -> argparse.Namespace:
        namespace: argparse.Namespace = qmp_control.build_parser().parse_args(["--socket", "RUN/test.sock", *arguments])
        return namespace

    def test_us_map_covers_printable_ascii(self) -> None:
        for character in string.printable[:95]:
            self.assertTrue(qmp_control.text_key_chord(character, "us"))

    def test_shifted_and_control_characters(self) -> None:
        self.assertEqual(qmp_control.text_key_chord("%", "us"), ("shift", "5"))
        self.assertEqual(qmp_control.text_key_chord("A", "us"), ("shift", "a"))
        self.assertEqual(qmp_control.text_key_chord("\\", "us"), ("backslash",))
        self.assertEqual(qmp_control.text_key_chord("\n", "us"), ("ret",))

    @mock.patch.object(qmp_control.time, "sleep")
    def test_type_keeps_one_client_and_reports_count(self, sleep: mock.MagicMock) -> None:
        arguments = self.parse("type", "a%", "--append-enter", "--hold-ms", "7", "--inter-key-ms", "11")
        client = FakeClient()
        result = qmp_control.run_operation(arguments, client)

        self.assertEqual(result["operator"]["characters-sent"], 3)
        self.assertEqual(len(client.calls), 6)
        first_down = client.events(0)
        percent_down = client.events(2)
        enter_down = client.events(4)
        self.assertEqual(first_down[0]["data"]["key"]["data"], "a")
        self.assertEqual(
            [event["data"]["key"]["data"] for event in percent_down],
            ["shift", "5"],
        )
        self.assertEqual(enter_down[0]["data"]["key"]["data"], "ret")
        self.assertEqual(sleep.call_count, 5)

    def test_unsupported_character_fails_before_input(self) -> None:
        arguments = self.parse("type", "ok\u00e9")
        client = FakeClient()
        with self.assertRaisesRegex(qmp_control.QmpError, "unsupported"):
            qmp_control.run_operation(arguments, client)
        self.assertEqual(client.calls, [])

    @mock.patch.object(qmp_control.time, "sleep")
    def test_partial_failure_reports_completed_characters(self, sleep: mock.MagicMock) -> None:
        arguments = self.parse("type", "ab")
        client = FakeClient(fail_on_call=3)
        with self.assertRaisesRegex(qmp_control.QmpError, "after 1/2 characters"):
            qmp_control.run_operation(arguments, client)

    @mock.patch.object(qmp_control.time, "sleep")
    def test_key_operation_remains_a_chord(self, sleep: mock.MagicMock) -> None:
        arguments = self.parse("key", "ctrl", "c")
        client = FakeClient()
        qmp_control.run_operation(arguments, client)
        down_events = client.events(0)
        up_events = client.events(1)
        self.assertEqual(
            [event["data"]["key"]["data"] for event in down_events],
            ["ctrl", "c"],
        )
        self.assertEqual(
            [event["data"]["key"]["data"] for event in up_events],
            ["c", "ctrl"],
        )


class QmpControlScreenTests(unittest.TestCase):
    def parse(self, *arguments: str) -> argparse.Namespace:
        namespace: argparse.Namespace = qmp_control.build_parser().parse_args(["--socket", "RUN/test.sock", *arguments])
        return namespace

    @mock.patch.object(qmp_control.time, "sleep")
    def test_watch_screen_reports_changed_frame(self, sleep: mock.MagicMock) -> None:
        with tempfile.TemporaryDirectory() as directory:
            capture = Path(directory) / "frame.ppm"
            arguments = self.parse(
                "watch-screen",
                str(capture),
                "--until",
                "changed",
                "--interval-ms",
                "0",
            )
            client = FakeClient(screen_frames=[b"frame-a", b"frame-b"])
            result = qmp_control.run_operation(arguments, client)

        self.assertEqual(result["operator"]["captures"], 2)
        self.assertNotEqual(result["operator"]["baseline-sha256"], result["operator"]["sha256"])
        self.assertEqual(sleep.call_count, 1)

    @mock.patch.object(qmp_control.time, "sleep")
    def test_watch_screen_reports_stable_samples(self, sleep: mock.MagicMock) -> None:
        with tempfile.TemporaryDirectory() as directory:
            capture = Path(directory) / "frame.ppm"
            arguments = self.parse(
                "watch-screen",
                str(capture),
                "--until",
                "stable",
                "--stable-samples",
                "3",
                "--interval-ms",
                "0",
            )
            client = FakeClient(screen_frames=[b"same", b"same", b"same"])
            result = qmp_control.run_operation(arguments, client)

        self.assertEqual(result["operator"]["captures"], 3)
        self.assertEqual(result["operator"]["stable-samples"], 3)
        self.assertEqual(sleep.call_count, 2)

    @mock.patch.object(qmp_control.time, "monotonic", side_effect=[0.0, 1.0])
    def test_watch_screen_timeout_reports_last_hash(self, monotonic: mock.MagicMock) -> None:
        with tempfile.TemporaryDirectory() as directory:
            capture = Path(directory) / "frame.ppm"
            arguments = self.parse(
                "watch-screen",
                str(capture),
                "--until",
                "changed",
                "--max-wait-ms",
                "100",
            )
            client = FakeClient(screen_frames=[b"same"])
            with self.assertRaisesRegex(qmp_control.QmpError, "last sha256="):
                qmp_control.run_operation(arguments, client)

    def test_watch_screen_rejects_invalid_baseline(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            capture = Path(directory) / "frame.ppm"
            arguments = self.parse(
                "watch-screen",
                str(capture),
                "--until",
                "changed",
                "--baseline-sha256",
                "not-a-digest",
            )
            client = FakeClient()
            with self.assertRaisesRegex(qmp_control.QmpError, "64 hexadecimal"):
                qmp_control.run_operation(arguments, client)
        self.assertEqual(client.calls, [])


if __name__ == "__main__":
    unittest.main()
