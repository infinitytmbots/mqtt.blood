#!/usr/bin/env python3
"""Prints what CHANGELOG.md says about a version, for its release on GitHub.

    python3 .github/scripts/release_notes.py 0.1.2 https://github.com/owner/repo
"""
import re
import sys


def notes(changelog, version, repository):
    found = re.search(rf"^## {re.escape(version)}[ \t]*\n(.*?)(?=^## |\Z)", changelog, re.M | re.S)
    if not found or not found[1].strip():
        raise SystemExit(f"CHANGELOG.md has nothing under '## {version}'")
    # A release has no folder of its own, so links to files need the whole address.
    base = f"{repository}/blob/v{version}/"
    return re.sub(r"\]\((?![a-z]+:|#|/)(?:\./)?", lambda _: f"]({base}", found[1].strip()) + "\n"


if __name__ == "__main__":
    with open("CHANGELOG.md", encoding="utf-8") as file:
        sys.stdout.write(notes(file.read(), sys.argv[1], sys.argv[2]))
