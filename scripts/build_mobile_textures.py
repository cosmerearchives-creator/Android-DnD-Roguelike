#!/usr/bin/env python3
"""Android-only texture budget for Forests of Hell.

Originals under godot/assets are NEVER modified. For every texture larger than
its cap this writes a downscaled copy under godot/mobile_textures/<same path>
and points godot/mobile_texture_manifest.json at it. The existing
addons/mobile_textures export plug-in then substitutes it in Android exports
only; Windows exports keep the originals.

Default is a dry run. Use --apply to write files and update the manifest.

  python scripts/build_mobile_textures.py            # report only
  python scripts/build_mobile_textures.py --apply    # write mobile copies

After --apply: open the project once in Godot (or run the headless import) so
the new files get .import data, then run the provenance/scope checks.
"""
import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "godot"
MANIFEST = GAME / "mobile_texture_manifest.json"
EXTS = {".png", ".jpg", ".jpeg"}

# Longest-edge caps, first matching prefix wins. Weapons and hair fill a small
# part of a phone screen; characters and buildings get more.
CAPS = [
    ("assets/weapons/", 1024),
    ("assets/appearance/", 1024),
    ("assets/final_character_weapons/", 1024),
    ("", 2048),
]


def cap_for(rel: str) -> int:
    for prefix, cap in CAPS:
        if rel.startswith(prefix):
            return cap
    return 2048


def is_normal_map(name: str) -> bool:
    return "normal" in name.lower()


def downscale(img: Image.Image, cap: int, normal: bool) -> Image.Image:
    w, h = img.size
    scale = cap / max(w, h)
    size = (max(1, round(w * scale)), max(1, round(h * scale)))
    out = img.resize(size, Image.LANCZOS)
    if normal and out.mode in ("RGB", "RGBA"):
        arr = np.asarray(out).astype(np.float32)
        vec = arr[..., :3] / 255.0 * 2.0 - 1.0
        length = np.maximum(np.linalg.norm(vec, axis=-1, keepdims=True), 1e-6)
        arr[..., :3] = (vec / length * 0.5 + 0.5) * 255.0
        out = Image.fromarray(np.clip(arr + 0.5, 0, 255).astype(np.uint8), out.mode)
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true")
    args = ap.parse_args()

    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    textures = manifest["textures"]
    sources = [
        p for p in (GAME / "assets").rglob("*")
        if p.suffix.lower() in EXTS and p.is_file()
    ]
    total_before = total_after = 0
    changed = 0
    for src in sorted(sources):
        rel = src.relative_to(GAME).as_posix()
        res = "res://" + rel
        img = Image.open(src)
        w, h = img.size
        cap = cap_for(rel)
        if max(w, h) <= cap:
            continue
        dest_rel = "mobile_textures/" + rel
        dest = GAME / dest_rel
        before = src.stat().st_size
        print(f"{rel}: {w}x{h} -> cap {cap}")
        if args.apply:
            img.load()
            out = downscale(img, cap, is_normal_map(src.name))
            dest.parent.mkdir(parents=True, exist_ok=True)
            if src.suffix.lower() in (".jpg", ".jpeg"):
                out.convert("RGB").save(dest, quality=92, optimize=True)
            else:
                out.save(dest, optimize=True)
            data = dest.read_bytes()
            textures[res] = {
                "mobile": "res://" + dest_rel,
                "width": out.size[0],
                "height": out.size[1],
                "sha256": hashlib.sha256(data).hexdigest(),
                "bytes": len(data),
            }
            total_after += len(data)
        total_before += before
        changed += 1
    print(f"\n{changed} textures over budget; originals total {total_before/1e6:.0f} MB")
    if args.apply:
        MANIFEST.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
        print(f"mobile copies total {total_after/1e6:.0f} MB; manifest updated")
    else:
        print("dry run only; re-run with --apply to write files")


if __name__ == "__main__":
    main()
