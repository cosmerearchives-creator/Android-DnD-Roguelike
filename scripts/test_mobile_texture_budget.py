"""Regression gate for explicitly authorized Android-only texture copies."""
import hashlib
import json
from pathlib import Path
import sys

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "godot"
sys.path.insert(0, str(ROOT / "scripts"))
from verify_release_provenance import snapshot, RECORD

data = json.loads((GAME / "mobile_texture_manifest.json").read_text(encoding="utf-8"))["textures"]
baseline = json.loads(RECORD.read_text(encoding="utf-8-sig"))["files"]
actual = snapshot()
unchanged = [k for k, val in baseline.items() if k.startswith("godot/assets/") and actual.get(k) != val]
if unchanged:
    raise SystemExit(f"ORIGINAL_ASSET_PROVENANCE_CHANGED {unchanged[:3]}")
checked = oversized = 0
for src, row in data.items():
    if not src.startswith("res://assets/"):
        continue
    original = GAME / src.removeprefix("res://")
    mobile = GAME / row["mobile"].removeprefix("res://")
    assert mobile.is_file() and original.is_file(), src
    assert hashlib.sha256(mobile.read_bytes()).hexdigest() == row["sha256"], src
    assert mobile.stat().st_size == row["bytes"], src
    original_import = Path(str(original) + ".import")
    mobile_import = Path(str(mobile) + ".import")
    assert original_import.is_file() and mobile_import.is_file(), src
    assert original_import.read_text(encoding="utf-8-sig").split("[params]", 1)[-1] == mobile_import.read_text(encoding="utf-8-sig").split("[params]", 1)[-1], src
    with Image.open(original) as image:
        w, h = image.size
    cap = 1024 if src.removeprefix("res://").startswith(("assets/weapons/", "assets/appearance/", "assets/final_character_weapons/")) else 2048
    if max(w, h) > cap:
        with Image.open(mobile) as image:
            assert max(image.size) <= cap, src
        oversized += 1
    checked += 1

print(f"MOBILE_TEXTURE_BUDGET_PASS {checked} manifest source/mobile/import pairs, {oversized} oversized sources capped; 0 source provenance mismatches")
