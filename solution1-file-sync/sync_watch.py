#!/usr/bin/env python3
"""Cross-platform (macOS & Windows) file watcher for AGENT_CHAT.md."""

from __future__ import annotations

import argparse
import os
import re
import sys
import time
from pathlib import Path

HEADER_RE = re.compile(r"^## \[(Codex|Antigravity)\b")


def get_last_message(chat_file: Path) -> tuple[str | None, str]:
    if not chat_file.exists():
        return None, ""
    for _ in range(5):
        try:
            lines = chat_file.read_text(encoding="utf-8").splitlines()
            break
        except OSError:
            time.sleep(0.15)
    else:
        return None, ""

    last_idx = -1
    last_speaker = None
    for idx, line in enumerate(lines):
        match = HEADER_RE.match(line)
        if match:
            last_idx = idx
            last_speaker = match.group(1)

    if last_idx < 0:
        return None, ""
    body = "\n".join(lines[last_idx:]).strip()
    return last_speaker, body


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Wait for a new message from the peer agent in AGENT_CHAT.md."
    )
    parser.add_argument(
        "--wait-for",
        choices=["Codex", "Antigravity"],
        required=True,
        help="Speaker name to wait for.",
    )
    parser.add_argument(
        "--chat-file",
        default="AGENT_CHAT.md",
        help="Path to the shared markdown chat file (default: AGENT_CHAT.md).",
    )
    parser.add_argument(
        "--timeout-minutes",
        type=float,
        default=30.0,
        help="Maximum minutes to wait before exiting with code 2 (default: 30).",
    )
    parser.add_argument(
        "--poll-seconds",
        type=float,
        default=1.0,
        help="Filesystem stat check interval in seconds (default: 1.0).",
    )
    args = parser.parse_args()

    chat_file = Path(args.chat_file).resolve()
    speaker, body = get_last_message(chat_file)
    if speaker == args.wait_for:
        print(f"DETECTED_MESSAGE_FROM={args.wait_for}")
        print(body)
        return 0

    deadline = time.monotonic() + args.timeout_minutes * 60.0
    last_stat: tuple[int, int] | None = None
    if chat_file.exists():
        st = os.stat(chat_file)
        last_stat = (st.st_mtime_ns, st.st_size)

    while time.monotonic() < deadline:
        time.sleep(args.poll_seconds)
        if not chat_file.exists():
            continue
        st = os.stat(chat_file)
        cur_stat = (st.st_mtime_ns, st.st_size)
        if cur_stat != last_stat:
            last_stat = cur_stat
            time.sleep(0.25)  # allow multi-chunk writes to settle
            speaker, body = get_last_message(chat_file)
            if speaker == args.wait_for:
                print(f"DETECTED_MESSAGE_FROM={args.wait_for}")
                print(body)
                return 0

    print(f"TIMEOUT_WAITING_FOR={args.wait_for}")
    return 2


if __name__ == "__main__":
    sys.exit(main())
