#!/usr/bin/env python3
"""Render a compact Claude Code status line from its JSON stdin payload."""

from __future__ import annotations

import json
import os
import sys
from typing import Any


def mapping(value: Any) -> dict[str, Any]:
    return value if isinstance(value, dict) else {}


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except (json.JSONDecodeError, UnicodeDecodeError):
        return 0

    if not isinstance(payload, dict):
        return 0

    model = mapping(payload.get("model")).get("display_name")
    directory = mapping(payload.get("workspace")).get("current_dir")
    percentage = mapping(payload.get("context_window")).get("used_percentage")

    parts: list[str] = []
    if isinstance(model, str) and model.strip():
        parts.append(model.strip())
    if isinstance(directory, str) and directory.strip():
        parts.append(os.path.basename(os.path.normpath(directory.strip())))
    if isinstance(percentage, (int, float)) and not isinstance(percentage, bool):
        parts.append(f"{percentage:.0f}% context")

    if parts:
        print(" | ".join(parts))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
