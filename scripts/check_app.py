"""Pack and validate one app the way Cognis Store does, with the Cognis from requirements.txt.

    python scripts/check_app.py apps/<package id> [--out dist]

Exits non-zero when the folder name is not the manifest id, the license is not Apache-2.0,
or the Cognis validator rejects the packed archive.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

LICENSE = "Apache-2.0"


def check(app: Path, out: Path) -> list[str]:
    manifest = json.loads((app / "cognis-package.json").read_text(encoding="utf-8"))
    problems = []
    if manifest.get("id") != app.name:
        problems.append(f"folder {app.name} does not match the manifest id {manifest.get('id')}")
    if manifest.get("license") != LICENSE:
        problems.append(f"license is {manifest.get('license')!r}, expected {LICENSE!r}")
    out.mkdir(parents=True, exist_ok=True)
    archive = out / f"{app.name}-{manifest.get('version')}.cognispkg"
    cli = [sys.executable, "-m", "cognis.packages"]
    subprocess.run([*cli, "pack", str(app), "--output", str(archive)], check=True)
    result = subprocess.run(
        [*cli, "validate", str(archive)], check=False, capture_output=True, text=True
    )
    report = json.loads(result.stdout)
    problems += [f"{item['path']}: {item['message']}" for item in report.get("errors", [])]
    if not report.get("ok") and not report.get("errors"):
        problems.append(f"the validator rejected the archive: {result.stderr.strip()}")
    return problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("app", type=Path, help="apps/<package id>")
    parser.add_argument("--out", type=Path, default=Path("dist"))
    args = parser.parse_args()
    problems = check(args.app.resolve(), args.out)
    for problem in problems:
        print(f"{args.app.name}: {problem}", file=sys.stderr)
    if not problems:
        print(f"{args.app.name}: ok")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
