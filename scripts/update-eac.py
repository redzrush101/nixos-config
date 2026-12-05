#!/usr/bin/env python3
"""Refresh the Easy Anti-Cheat service pin in version.json."""

import base64
import hashlib
import json
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VERSION_FILE = ROOT / "pkgs/easyanticheat-eos/version.json"

# Epic ships a ~3.8 MB ELF. Anything else is an error page or a truncated
# download, and pinning it would break every build.
MIN_SIZE = 1_000_000
MAX_SIZE = 20_000_000


def digest(data: bytes) -> str:
    """SRI, the form fetchurl and version.json use."""
    return "sha256-" + base64.b64encode(hashlib.sha256(data).digest()).decode()


def reject(data: bytes) -> str:
    if data[:4] != b"\x7fELF":
        return "not an ELF file (the endpoint probably served an error page)"
    if not MIN_SIZE < len(data) < MAX_SIZE:
        return f"unexpected size {len(data)} bytes"
    return ""


def main() -> int:
    pin = json.loads(VERSION_FILE.read_text())
    previous = pin.get("sha256")
    origin = pin["url"]

    request = urllib.request.Request(
        origin, headers={"User-Agent": "nixos-config-eac-pin/1"}
    )
    try:
        with urllib.request.urlopen(request, timeout=120) as response:
            data = response.read()
    except Exception as error:
        print(f"skipping update, keeping pinned version: {error}")
        return 0

    problem = reject(data)
    if problem:
        print(f"refusing to pin {origin}: {problem}", file=sys.stderr)
        return 1

    current = digest(data)
    if current == previous:
        print(f"unchanged: {origin} {current}")
        return 0

    pin["sha256"] = current
    VERSION_FILE.write_text(json.dumps(pin, indent=2) + "\n")
    print(f"updated: {origin}\n  {previous} -> {current}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
