#!/usr/bin/env python3
"""Offline CI regression cases for skip/rebuild, output and integrity gates."""
import hashlib
import json
import pathlib
import tempfile

from export_changed_content_packs_v223 import export_changed
from verify_incremental_content_v223 import check

GROUPS = ("characters", "environment", "weapon-animations",
          "weapons-a-g", "weapons-h-p", "weapons-q-z")
TAG = "v0.3.223"


def scenario(changed: dict, groups=GROUPS):
    with tempfile.TemporaryDirectory() as temporary:
        root = pathlib.Path(temporary)
        layout = {}
        reuse = {}
        for platform in ("android", "windows"):
            layout[platform + "_packs"] = []
            reuse[platform] = {}
            for group in groups:
                name = f"foh-{platform}-{group}.pck"
                item = {"id": group, "preset": f"{platform} Pack {group}", "file": name}
                layout[platform + "_packs"].append(item)
                if group not in changed.get(platform, set()):
                    reuse[platform][group] = {
                        "id": group, "file": name, "release": "v0.3.220",
                        "url": f"https://github.com/test/releases/download/v0.3.220/{name}",
                        "size": 4020, "sha256": "a" * 64}
        seen = []

        def fake_runner(command, check):
            assert check is True
            name = pathlib.Path(command[-1]).name
            assert command[-2].lower().endswith(" pack " + pathlib.Path(name).stem.split("foh-")[1].split("-", 1)[1])
            seen.append(name)
            (root / name).write_bytes(b"Unmodified CI test contents" * 100)
        actual = export_changed(layout, reuse, root, fake_runner)
        expected = sum(len(v) for v in changed.values())
        assert len(seen) == expected, (seen, expected)
        assert sum(map(len, actual.values())) == expected
        for platform in ("android", "windows"):
            rows = []
            for row in layout[platform + "_packs"]:
                group = row["id"]
                if group in reuse[platform]:
                    rows.append(reuse[platform][group])
                    assert not (root / row["file"]).exists()
                else:
                    path = root / row["file"]
                    rows.append({
                        "id": group, "file": row["file"], "release": TAG,
                        "size": path.stat().st_size,
                        "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
            (root / f"content-{platform}.json").write_text(json.dumps({"packs": rows}))
        (root / "content-layout.json").write_text(json.dumps(layout))
        (root / "content-reuse-plan.json").write_text(json.dumps(reuse))
        verified = check(root, TAG)
        for platform in ("android", "windows"):
            assert verified[platform]["new"] == len(changed.get(platform, set()))
            assert verified[platform]["reused"] + verified[platform]["new"] == len(groups)
        if expected:
            changed_file = root / seen[0]
            original = changed_file.read_bytes()
            changed_file.write_bytes(original + b"corrupt")
            try:
                check(root, TAG)
                raise AssertionError("Corrupted PCK was accepted")
            except ValueError:
                pass
        print("CI_INCREMENTAL_SCENARIO_OK", changed, "exported", len(seen), flush=True)


scenario({})
scenario({"android": {"characters"}, "windows": {"environment"}})
scenario({"android": set(GROUPS), "windows": set(GROUPS)})
scenario({"android":{"characters"},"windows":{"environment"}}, ("characters","environment"))
scenario({"android":{"characters","environment"},"windows":{"characters","environment"}}, ("characters","environment"))
print("CI_INCREMENTAL_ALL_CASES_OK 0/2/12 pack exports, verified historical refs, corruption rejected")
