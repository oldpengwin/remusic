#!/usr/bin/env python3
"""Run the Flutter test suite on a host where Flutter is not on PATH.

Usage:
    python test/run_tests.py [flutter test arguments...]

The repository's real tests are the Dart suites under test/. This runner only
locates the SDK and forwards the exit status, so the same command works from
the Windows build host and from CI.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def flutter_binary() -> str:
    override = os.environ.get("FLUTTER_BIN")
    if override:
        return override

    on_path = shutil.which("flutter")
    if on_path:
        return on_path

    candidates = [
        Path.home() / "Documents" / "flutter" / "bin" / "flutter.bat",
        Path.home() / "Documents" / "flutter" / "bin" / "flutter",
        Path.home() / "flutter" / "bin" / "flutter",
    ]
    for candidate in candidates:
        if candidate.is_file():
            return str(candidate)

    raise SystemExit(
        "Flutter SDK not found. Set FLUTTER_BIN or put flutter on PATH."
    )


def main() -> int:
    command = [flutter_binary(), "test", *sys.argv[1:]]
    print("+", " ".join(command), flush=True)
    return subprocess.call(command, cwd=ROOT)


if __name__ == "__main__":
    raise SystemExit(main())
