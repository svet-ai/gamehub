#!/usr/bin/env python3
"""Prints version.json for the in-app updater (used by .github/workflows/build-apk.yml).

Environment: TAG, REPO, APK (file name), SHA (hex sha256), VERSION_NAME, VERSION_CODE,
NOTES (release body), MIN_SUPPORTED_VERSION_CODE (optional), FORCE_MANDATORY (optional "true"),
APK_URL (optional: full https address of the APK, e.g. on the website, instead of the release).

Release notes may contain per-language sections:
    [kk] ... [ru] ... [en] ...
Text outside sections is used as the default. Put "[mandatory]" anywhere in the notes to force
the update for everyone.
"""
import json
import os
import re
import sys


def parse_notes(body: str) -> tuple[dict, bool]:
    mandatory = "[mandatory]" in body.lower()
    body = re.sub(r"(?i)\[mandatory\]", "", body)
    parts = re.split(r"(?im)^\s*\[(kk|ru|en)\]\s*$", body)
    notes = {}
    default = parts[0].strip()
    for i in range(1, len(parts) - 1, 2):
        notes[parts[i].lower()] = parts[i + 1].strip()
    if default:
        notes["default"] = default
    elif notes:
        notes["default"] = notes.get("en") or next(iter(notes.values()))
    else:
        notes["default"] = ""
    return notes, mandatory


def main() -> int:
    e = os.environ
    sha = e["SHA"].strip().lower()
    if not re.fullmatch(r"[0-9a-f]{64}", sha):
        print("invalid SHA", file=sys.stderr)
        return 1
    notes, mandatory = parse_notes(e.get("NOTES", "") or "")
    min_supported = int(e.get("MIN_SUPPORTED_VERSION_CODE") or 0)
    doc = {
        "version_name": e["VERSION_NAME"],
        "version_code": int(e["VERSION_CODE"]),
        "apk_url": e.get("APK_URL") or f"https://github.com/{e['REPO']}/releases/download/{e['TAG']}/{e['APK']}",
        "release_notes": notes,
        "min_supported_version_code": min_supported,
        "mandatory": mandatory or (e.get("FORCE_MANDATORY", "").lower() == "true"),
        "sha256": sha,
    }
    json.dump(doc, sys.stdout, ensure_ascii=False, indent=2)
    print()
    return 0


if __name__ == "__main__":
    sys.exit(main())
