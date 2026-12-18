#!/usr/bin/env python3
"""Lists strings that have no English translation.

Reads the XLIFF files that `xcodebuild -exportLocalizations -exportLanguage en` writes and fails
when a string the app shows has no <target>. Usage: l10n_check.py <export folder>
"""
import pathlib
import sys
import xml.etree.ElementTree as ET

NS = "{urn:oasis:names:tc:xliff:document:1.2}"
# Strings with nothing to translate (empty text, a bare number).
IGNORED = {"", "0"}


def main(root: str) -> int:
    files = sorted(pathlib.Path(root).rglob("*.xliff"))
    if not files:
        print(f"no .xliff under {root}")
        return 1
    missing = []
    for path in files:
        for file in ET.parse(path).getroot().iter(f"{NS}file"):
            for unit in file.iter(f"{NS}trans-unit"):
                key = unit.get("id", "")
                if key.split("|==|")[0] in IGNORED or unit.get("translate") == "no":
                    continue
                target = unit.find(f"{NS}target")
                if target is None or not "".join(target.itertext()).strip():
                    missing.append(f"{file.get('original')}: {key}")
    for line in missing:
        print("no English:", line)
    print(f"{len(missing)} string(s) without English")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "l10n"))
