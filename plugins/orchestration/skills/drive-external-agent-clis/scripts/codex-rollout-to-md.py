#!/usr/bin/env python3
"""Render a Codex rollout JSONL as a Markdown transcript a Claude agent can read.

Codex stores reasoning and inter-agent payloads encrypted, so the transcript
carries what stays readable: session metadata, goal updates, compaction
summaries (the agent's own condensed memory, kept whole), user and assistant
messages, and each tool call with its output trimmed. The newest compaction
summary plus the turns after it is the state a successor needs; --since-last-
compaction renders only that tail.

Usage: codex-rollout-to-md.py ROLLOUT.jsonl [--out FILE] [--call-chars N]
       [--output-chars N] [--since-last-compaction]
"""

import argparse
import json
import re
import sys
from typing import Any


def text_of(content: object) -> str:
    parts: list[str] = []
    for item in content if isinstance(content, list) else []:
        if isinstance(item, dict) and item.get("type") in (
            "input_text",
            "output_text",
            "text",
        ):
            parts.append(str(item.get("text", "")))
        elif isinstance(item, dict) and item.get("type") == "encrypted_content":
            parts.append("[encrypted payload]")
    return "\n".join(parts)


def trim(s: str, n: int) -> str:
    s = s.strip()
    return s if len(s) <= n else s[:n] + f"\n... [{len(s) - n} more chars]"


def call_summary(name: object, raw: object) -> str:
    # exec calls wrap a shell command in a small JS program; show the command.
    m = re.search(r'cmd:\s*"((?:[^"\\]|\\.)*)"', str(raw or ""))
    if m:
        try:
            return "$ " + str(json.loads('"' + m.group(1) + '"'))
        except ValueError:
            return "$ " + m.group(1)
    return f"{name}: {raw}"


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("rollout")
    ap.add_argument("--out")
    ap.add_argument("--call-chars", type=int, default=700)
    ap.add_argument("--output-chars", type=int, default=900)
    ap.add_argument("--since-last-compaction", action="store_true")
    a = ap.parse_args()

    with open(a.rollout, encoding="utf-8") as handle:
        records: list[dict[str, Any]] = [json.loads(line) for line in handle if line.strip()]
    start = 0
    if a.since_last_compaction:
        for i, o in enumerate(records):
            if o.get("type") == "compacted":
                start = i

    out: list[str] = []
    for o in records[start:]:
        ts = (o.get("timestamp") or "")[:19]
        t = o.get("type")
        p = o.get("payload") or {}
        pt = p.get("type") if isinstance(p, dict) else None
        if t == "session_meta":
            out.append(
                f"# Codex session {p.get('id', '')}\n\ncwd `{p.get('cwd', '')}`, "
                f"cli {p.get('cli_version', '')}, started {ts}\n"
            )
        elif t == "compacted":
            out.append(f"\n## Compaction summary ({ts})\n\n{p.get('message', '')}\n")
        elif t == "event_msg" and pt == "thread_goal_updated":
            out.append(f"\n## Goal updated ({ts})\n\n{json.dumps(p.get('goal', p))[:2000]}\n")
        elif t == "event_msg" and pt in (
            "task_started",
            "task_complete",
            "turn_aborted",
        ):
            out.append(f"\n---- {pt} {ts} ----\n")
        elif t == "response_item" and pt == "message":
            role = p.get("role")
            body = text_of(p.get("content"))
            if role == "user" and body.startswith("<codex_internal_context"):
                body = trim(body, 1500)
            if role in ("user", "assistant") and body.strip():
                tag = p.get("phase") or role
                out.append(f"\n**{role} ({tag}, {ts})**\n\n{body.strip()}\n")
        elif t == "response_item" and pt in ("custom_tool_call", "function_call"):
            raw = p.get("input") if pt == "custom_tool_call" else p.get("arguments")
            out.append(f"\n```\n{trim(call_summary(p.get('name'), raw), a.call_chars)}\n```\n")
        elif t == "response_item" and pt in (
            "custom_tool_call_output",
            "function_call_output",
        ):
            raw = p.get("output")
            body = text_of(raw) if isinstance(raw, list) else str(raw)
            out.append(f"\n> output:\n```\n{trim(body, a.output_chars)}\n```\n")

    text = "".join(out)
    if a.out:
        with open(a.out, "w", encoding="utf-8") as f:
            f.write(text)
    else:
        sys.stdout.write(text)


if __name__ == "__main__":
    main()
