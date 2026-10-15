#!/usr/bin/env python3
"""Verify AeroSpace ``if.app-id`` values exist on this machine.

AeroSpace silently ignores invalid app IDs, so typos in ``on-window-detected``
rules never produce an error.  This script cross-checks every ``if.app-id``
against:

1. Apps currently running (``aerospace list-apps``).
2. Apps installed on disk, via the Spotlight index.

``if.app-id-regex-substring`` values are only sanity checked for obvious
problems (empty value), since a regex can legitimately match many IDs.

Usage:
    check-aerospace-app-ids.py [config.toml] ...
"""

import argparse
import re
import subprocess
import sys
from pathlib import Path

APP_ID_RE = re.compile(r"^if\.app-id\s*=\s*['\"]([^'\"]+)['\"]\s*(#.*)?$")
APP_ID_REGEX_RE = re.compile(
    r"^if\.app-id-regex-substring\s*=\s*['\"]([^'\"]+)['\"]\s*(#.*)?$"
)

# Bundle IDs that are allowed to be missing on the machine running this
# check.  Useful for apps you own rules for but use on other machines.
ALLOWED_IDS = set()


def running_app_ids() -> set[str]:
    try:
        out = subprocess.run(
            ["aerospace", "list-apps"], capture_output=True, text=True
        )
    except FileNotFoundError:
        return set()
    ids = set()
    # Format: "<window-id> | <bundle-id> | <app-name>"
    for line in out.stdout.splitlines():
        parts = [part.strip() for part in line.split("|")]
        if len(parts) >= 2 and parts[1]:
            ids.add(parts[1])
    return ids


def spotlight_installed(bundle_id: str) -> bool:
    out = subprocess.run(
        ["mdfind", f"kMDItemCFBundleIdentifier == '{bundle_id}'"],
        capture_output=True,
        text=True,
    )
    return bool(out.stdout.strip())


def parse_file(path: Path) -> list[str]:
    """Return descriptive issues for app ids found in one config file."""
    issues = []
    known = running_app_ids()
    for lineno, raw_line in enumerate(path.read_text().splitlines(), 1):
        line = raw_line.strip()
        if match := APP_ID_REGEX_RE.match(line):
            value = match.group(1)
            if len(value) < 2:
                issues.append(
                    f"{path}:{lineno}: suspicious regex app id "
                    f"'{value}' looks too short to be useful"
                )
            continue
        if match := APP_ID_RE.match(line):
            value = match.group(1)
            if value in known:
                continue
            if value in ALLOWED_IDS:
                continue
            if spotlight_installed(value):
                known.add(value)
                continue
            issues.append(
                f"{path}:{lineno}: unknown app id '{value}' "
                f": not running and not found by Spotlight "
                f"(delete-if-wrong, or add to ALLOWED_IDS)"
            )
    return issues


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("configs", nargs="*", type=Path)
    args = parser.parse_args()
    configs = args.configs or [Path.home() / "GitHub" / "dotfiles" / "aerospace.toml"]
    issues: list[str] = []
    for config in configs:
        issues.extend(parse_file(config))
    for issue in issues:
        print(issue, file=sys.stderr)
    return 1 if issues else 0


if __name__ == "__main__":
    sys.exit(main())
