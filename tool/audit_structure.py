"""Report lightweight Dart structure indicators from the project root.

Counts files with formatting, import, empty catch, repeated block or length
flags. Repeated blocks and file length need human review. This report does not
replace Flutter analysis or tests and does not fail on flagged files.
"""

from collections import defaultdict
from pathlib import Path
import re
import subprocess
import sys

files = {
    p
    for p in Path("lib").rglob("*.dart")
    if not p.match("lib/l10n/app_localizations*.dart") and not p.name.endswith(".g.dart")
}
if not files:
    sys.exit("Run from the project root with lib/ present.")

issues = defaultdict(set)
blocks = defaultdict(set)
for path in sorted(files):
    source = path.read_text(encoding="utf-8")
    lines = source.splitlines()
    if len(lines) > 400:
        issues["over_400_lines"].add(path)
    if re.search(r"catch\s*\([^)]*\)\s*\{\s*\}", source):
        issues["empty_catch"].add(path)
    for uri in re.findall(r"""^\s*(?:import|export)\s+['"]([^'"]+)""", source, re.M):
        if "domain" in path.parts and (
            uri.startswith(("dart:io", "package:flutter", "package:path_provider/"))
            or any(part in uri.split("/") for part in ("presentation", "data", "l10n"))
        ):
            issues["domain_import"].add(path)
        if "data" in path.parts and "presentation" in uri.split("/"):
            issues["data_import"].add(path)
    code = [s.strip() for s in lines if s.strip() and not s.strip().startswith("//")]
    for i in range(len(code) - 19):
        blocks[tuple(code[i : i + 20])].add(path)
for matches in blocks.values():
    if len(matches) > 1:
        issues["shared_20_lines"].update(matches)

formatted = subprocess.run(
    ["dart", "format", "--output=none", "lib"],
    text=True,
    check=True,
    stdout=subprocess.PIPE,
).stdout
for line in formatted.splitlines():
    if line.startswith("Changed "):
        path = Path(line.removeprefix("Changed "))
        if path in files:
            issues["format"].add(path)

failed = set()
for key in (
    "format",
    "domain_import",
    "data_import",
    "empty_catch",
    "shared_20_lines",
    "over_400_lines",
):
    paths = issues[key]
    failed.update(paths)
    print(key, len(paths))
    if "--list" in sys.argv:
        for path in sorted(paths):
            print(" ", path)
passed = len(files) - len(failed)
print(f"clean {passed}/{len(files)} ({100 * passed / len(files):.2f}%), flagged {len(failed)}")
