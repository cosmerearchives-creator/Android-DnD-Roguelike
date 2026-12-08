#!/usr/bin/env python3
"""Export only changed content PCKs. Reused packs remain on verified releases.

Must run after plan_content_reuse_v221 and test_stable_content_v221.
Never changes original assets, their import settings, or historical releases.
"""
import json
import os
import pathlib
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[1]


def export_changed(layout: dict, reuse: dict, output: pathlib.Path, execute=subprocess.run) -> dict:
    generated = {}
    for platform in ("android", "windows"):
        plans = layout[platform + "_packs"]
        reused = reuse[platform]
        expected = {entry["id"] for entry in plans}
        if not plans or len(plans) != len(expected) or not set(reused).issubset(expected):
            raise ValueError("Incorrect pack layout/reuse coverage for " + platform)
        generated[platform] = []
        for item in plans:
            group = item["id"]
            pack = output / item["file"]
            if pack.parent != output or pack.name != item["file"] or not pack.name.startswith("foh-" + platform + "-") or pack.suffix != ".pck":
                raise ValueError("Unsafe pack output path: " + str(pack))
            if group in reused:
                historical = reused[group]
                if historical["id"] != group or historical["file"] != item["file"]:
                    raise ValueError("Mismatched reused group " + group)
                if pack.exists():
                    raise ValueError("Reused pack has unexpected local output: " + str(pack))
                print("SKIP_VERIFIED_REUSED_PACK", platform, group, historical["release"], flush=True)
                continue
            cmd = [os.environ.get("GODOT", "godot"), "--headless", "--path", "godot", "--export-pack",
                   item["preset"], "../dist/" + item["file"]]
            print("EXPORT_CHANGED_CONTENT_PACK", platform, group, flush=True)
            execute(cmd, check=True)
            if not pack.is_file() or pack.stat().st_size <= 1000:
                raise ValueError("Changed pack export missing/empty: " + str(pack))
            generated[platform].append(item["file"])
    print("INCREMENTAL_CONTENT_EXPORT_OK",
          {p: len(generated[p]) for p in generated}, flush=True)
    return generated


def main() -> None:
    output = ROOT / "dist"
    layout = json.loads((output / "content-layout.json").read_text(encoding="utf-8"))
    reuse = json.loads((output / "content-reuse-plan.json").read_text(encoding="utf-8"))
    export_changed(layout, reuse, output)


if __name__ == "__main__":
    main()
