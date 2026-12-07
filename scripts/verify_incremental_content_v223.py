#!/usr/bin/env python3
"""Fail-closed post-export gate: published packs reused, new packs hashed.

For unchanged packs, source fingerprint and GitHub release SHA/size validation
happen in plan_content_reuse_v221. This gate never fetches those large bytes.
"""
from pathlib import Path
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]


def check(dist: Path, current_tag: str) -> dict:
    reuse = json.loads((dist / "content-reuse-plan.json").read_text(encoding="utf-8"))
    layout = json.loads((dist / "content-layout.json").read_text(encoding="utf-8"))
    result = {}
    for platform in ("android", "windows"):
        manifest = json.loads((dist / f"content-{platform}.json").read_text(encoding="utf-8"))
        expected = {x["id"]: x for x in layout[f"{platform}_packs"]}
        rows = {x["id"]: x for x in manifest["packs"]}
        if not expected or len(expected) != len(layout[f"{platform}_packs"]) or len(rows) != len(manifest["packs"]) or set(expected) != set(rows):
            raise ValueError("Incomplete platform content manifest: " + platform)
        if not set(reuse[platform]).issubset(expected):
            raise ValueError("Unknown reused content group")
        result[platform] = {"reused": 0, "new": 0}
        for group, original in expected.items():
            row = rows[group]
            path = dist / original["file"]
            if path.parent != dist or path.suffix != ".pck":
                raise ValueError("Unsafe new pack path")
            if row["file"] != original["file"]:
                raise ValueError("Unexpected pack filename")
            if group in reuse[platform]:
                if row != reuse[platform][group]:
                    raise ValueError("Reused pack manifest diverged from verified historical pack")
                if path.exists():
                    raise ValueError("Unchanged content was rebuilt (and may be uploaded): " + str(path))
                result[platform]["reused"] += 1
                continue
            if row["release"] != current_tag:
                raise ValueError("Changed content must target current release")
            if not path.is_file() or path.stat().st_size <= 1000:
                raise ValueError("Missing changed content pack")
            if row["size"] != path.stat().st_size:
                raise ValueError("Changed pack size mismatch")
            with path.open("rb") as stream:
                digest = hashlib.file_digest(stream, "sha256").hexdigest()
            if digest != row["sha256"]:
                raise ValueError("Changed pack SHA mismatch")
            result[platform]["new"] += 1
    print("INCREMENTAL_PACK_MANIFEST_GATE_OK", result, flush=True)
    return result


if __name__ == "__main__":
    values = dict(line.split("=", 1) for line in (ROOT / "version.properties").read_text().splitlines() if "=" in line)
    check(ROOT / "dist", "v" + values["versionName"])
