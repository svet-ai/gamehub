#!/usr/bin/env python3
"""Single source of truth for the app version: the `version:` line of pubspec.yaml.

    version: MAJOR.MINOR.PATCH+BUILD

MAJOR.MINOR.PATCH is the Android versionName / iOS CFBundleShortVersionString and BUILD is the
Android versionCode / iOS CFBundleVersion. Flutter writes both into the APK, and Settings → About
reads them back from the installed package, so the screen always matches the APK.

Commands
  show                     print "1.2.3+45"
  name | build             print only the name or only the build number
  check [--tag vX.Y.Z]     validate before a build (used by CI):
                             * the version is MAJOR.MINOR.PATCH+BUILD
                             * CHANGELOG.md has a section for this version and build
                             * versions and build numbers in CHANGELOG.md are unique and increasing
                             * an existing git tag vX.Y.Z must point at this commit (never reused)
                             * --tag must equal v<name> (release builds)
  bump major|minor|patch   raise the version, add 1 to the build number and add a CHANGELOG
                           section to fill in
  notes [X.Y.Z]            print the release notes of a version from CHANGELOG.md (default: current)
"""
import datetime
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PUBSPEC = ROOT / "pubspec.yaml"
CHANGELOG = ROOT / "CHANGELOG.md"

VERSION_RE = re.compile(r"^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$", re.M)
SECTION_RE = re.compile(r"^## \[(\d+\.\d+\.\d+)\] \(build (\d+)\)(?: - (\d{4}-\d{2}-\d{2}))?\s*$", re.M)


def read_version():
    m = VERSION_RE.search(PUBSPEC.read_text(encoding="utf-8"))
    if not m:
        raise SystemExit("pubspec.yaml: version must look like 1.2.3+4")
    major, minor, patch, build = map(int, m.groups())
    return (major, minor, patch), build


def name_of(v):
    return "%d.%d.%d" % v


def changelog_sections():
    if not CHANGELOG.exists():
        return []
    text = CHANGELOG.read_text(encoding="utf-8")
    matches = list(SECTION_RE.finditer(text))
    out = []
    for i, m in enumerate(matches):
        end = matches[i + 1].start() if i + 1 < len(matches) else len(text)
        out.append({"name": m.group(1), "build": int(m.group(2)), "body": text[m.end():end].strip()})
    return out


def git(*args):
    try:
        return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()
    except (subprocess.CalledProcessError, FileNotFoundError):
        return ""


def check(tag=None):
    errors = []
    v, build = read_version()
    name = name_of(v)
    if build < 1:
        errors.append("build number must be at least 1")
    sections = changelog_sections()
    if not sections:
        errors.append("CHANGELOG.md has no '## [X.Y.Z] (build N)' sections")
    else:
        top = sections[0]
        if (top["name"], top["build"]) != (name, build):
            errors.append(
                f"the newest CHANGELOG.md section is {top['name']} (build {top['build']}), "
                f"but pubspec.yaml says {name}+{build}"
            )
        if not top["body"]:
            errors.append(f"CHANGELOG.md section {name} has no release notes")
        names = [s["name"] for s in sections]
        builds = [s["build"] for s in sections]
        for n in set(names):
            if names.count(n) > 1:
                errors.append(f"version {n} appears twice in CHANGELOG.md (versions are never reused)")
        for b in set(builds):
            if builds.count(b) > 1:
                errors.append(f"build number {b} appears twice in CHANGELOG.md (build numbers are never reused)")
        for newer, older in zip(sections, sections[1:]):
            if newer["build"] <= older["build"]:
                errors.append(f"build {newer['build']} ({newer['name']}) is not greater than build {older['build']} ({older['name']})")
            nv = tuple(map(int, newer["name"].split(".")))
            ov = tuple(map(int, older["name"].split(".")))
            if nv <= ov:
                errors.append(f"version {newer['name']} is not greater than {older['name']}")
    existing = git("rev-list", "-n", "1", f"v{name}")
    head = git("rev-parse", "HEAD")
    if existing and head and existing != head:
        errors.append(f"tag v{name} already exists on another commit: raise the version with 'tools/version.py bump'")
    if tag is not None and tag.lstrip("v") != name:
        errors.append(f"release tag {tag} does not match pubspec.yaml version {name} (expected v{name})")
    if errors:
        for e in errors:
            print(f"::error::{e}" if "GITHUB_ACTIONS" in __import__("os").environ else f"error: {e}", file=sys.stderr)
        return 1
    print(f"version OK: {name}+{build}")
    return 0


def bump(part):
    v, build = read_version()
    major, minor, patch = v
    if part == "major":
        v = (major + 1, 0, 0)
    elif part == "minor":
        v = (major, minor + 1, 0)
    elif part == "patch":
        v = (major, minor, patch + 1)
    else:
        raise SystemExit("bump major|minor|patch")
    build += 1
    text = PUBSPEC.read_text(encoding="utf-8")
    PUBSPEC.write_text(VERSION_RE.sub(f"version: {name_of(v)}+{build}", text, count=1), encoding="utf-8")
    today = datetime.date.today().isoformat()
    section = f"## [{name_of(v)}] (build {build}) - {today}\n\n[kk]\n- \n[ru]\n- \n[en]\n- \n\n"
    log = CHANGELOG.read_text(encoding="utf-8") if CHANGELOG.exists() else "# Changelog\n\n"
    first = SECTION_RE.search(log)
    log = log[: first.start()] + section + log[first.start():] if first else log + section
    CHANGELOG.write_text(log, encoding="utf-8")
    print(f"{name_of(v)}+{build}  (fill in the notes in CHANGELOG.md)")
    return 0


def notes(version=None):
    v, _ = read_version()
    want = version or name_of(v)
    for s in changelog_sections():
        if s["name"] == want.lstrip("v"):
            print(s["body"])
            return 0
    print(f"no CHANGELOG.md section for {want}", file=sys.stderr)
    return 1


def main(argv):
    cmd = argv[1] if len(argv) > 1 else "show"
    v, build = read_version()
    if cmd == "show":
        print(f"{name_of(v)}+{build}")
    elif cmd == "name":
        print(name_of(v))
    elif cmd == "build":
        print(build)
    elif cmd == "check":
        tag = argv[argv.index("--tag") + 1] if "--tag" in argv else None
        return check(tag)
    elif cmd == "bump":
        return bump(argv[2] if len(argv) > 2 else "")
    elif cmd == "notes":
        return notes(argv[2] if len(argv) > 2 else None)
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
