"""Fail the Android build if retired characters accidentally reappear."""
from pathlib import Path
import json
import struct

root = Path(__file__).resolve().parents[1]
assets = root/"godot"/"assets"
allowed = {
    "human_adventurer.glb", "goblin_warrior.glb", "fire_beetle.glb",
    "male_human.glb", "male_human_leather_armored.glb", "twig_blight.glb", "wolf_quadruped.glb",
    "humanoid_mixamo_animation_library.glb", "pine.glb", "broadleaf.glb",
    "boulder.glb",
}
reviewed_players = {
    "female_topology_quad.glb": "a512beac30253380f8837912139f3637a645a0faffbb85154000709ed112808a",
    "male_topology_quad.glb": "603d32a9c389c5f1f6fc6850253c85ba64e78763466e4c325be6acaa55b45435",
    "male_no_race_base.glb": "f2177fca8f04bf70b76dd1ac32c0e69a44052de454e9cf34eb67d8ef89c12bc0",
    "female_no_race_base.glb": "739554a67c1a3d7be2b591f965751b8a41ab8f29aa1fccdc5d13eef8b19655f8",
    "femalegobsimpleskel.glb": "80867782a2771d4317db9c34f43891fa6bfd1b3fa6a58965847b5c5a5700e903",
    "female_leather_trial.glb": "61563c7fc1015902b1935fdd21fd7d1c13c417183d5ca9a8b9dc93d64c68d613",
    "human_adventurer_modular.glb": "88b982e8333f053115be0f0f4f8def6ba275fc79e8407cd7c77fdff23b314cb9",
}
allowed.update(reviewed_players)
existing = {file.name for file in assets.glob("*.glb")}
unexpected = sorted(existing - allowed)
missing = sorted(allowed - existing)
assert not unexpected, f"Retired GLB characters reappeared: {unexpected}"
assert not missing, f"Required GLB assets missing: {missing}"
assert not list(assets.glob("katie*.png")), "Old duplicate Katie textures still present"
assert not list(assets.glob("*.blend*")), "Old unshipped Blender source still in game assets"


def gltf_info(name):
    blob = (assets/name).read_bytes()
    magic, version, total = struct.unpack_from("<4sII", blob)
    assert magic == b"glTF" and version == 2 and total == len(blob), name
    json_len, kind = struct.unpack_from("<I4s", blob, 12)
    assert kind == b"JSON", name
    return json.loads(blob[20:20+json_len])


human = gltf_info("human_adventurer.glb")
goblin = gltf_info("goblin_warrior.glb")
shared = gltf_info("humanoid_mixamo_animation_library.glb")
beetle = gltf_info("fire_beetle.glb")
assert len(human.get("skins", [])) == 1 and len(human.get("animations", [])) == 20
assert len(goblin.get("skins", [])) == 1
assert "Axe_Spin_Attack" in [a["name"] for a in goblin.get("animations", [])]
assert len(shared.get("animations", [])) == 20
assert len(gltf_info("male_human.glb").get("skins", [])) == 1
assert len(gltf_info("twig_blight.glb").get("skins", [])) == 1
assert len(gltf_info("twig_blight.glb")["skins"][0]["joints"]) == 28
assert len(gltf_info("male_human.glb")["skins"][0]["joints"]) == 84
armored = gltf_info("male_human_leather_armored.glb")
assert len(armored.get("skins", [])) == 1 and len(armored["skins"][0]["joints"]) == 84
assert len(armored["meshes"]) == 2 and len(armored.get("animations", [])) == len(gltf_info("male_human.glb").get("animations", []))
assert {armored["nodes"][i]["name"] for i in armored["skins"][0]["joints"]} == {gltf_info("male_human.glb")["nodes"][i]["name"] for i in gltf_info("male_human.glb")["skins"][0]["joints"]}
assert "Shield_Push_Left" in [a["name"] for a in gltf_info("twig_blight.glb")["animations"]]
assert len(beetle.get("skins", [])) == 1
wolf = gltf_info("wolf_quadruped.glb")
assert len(wolf.get("skins", [])) == 1 and len(wolf["skins"][0]["joints"]) == 46
assert {a["name"] for a in wolf["animations"]} == {"dog_dog_over","dog_idle1","dog_run","leopard_skill_feipu"}
asset_total = sum(p.stat().st_size for p in assets.iterdir() if p.is_file())
import hashlib
for name, expected in reviewed_players.items():
    assert hashlib.sha256((assets/name).read_bytes()).hexdigest() == expected, name
    info = gltf_info(name)
    expected_bones = {
        "femalegobsimpleskel.glb": 28,
        "female_no_race_base.glb": 66,
        "male_no_race_base.glb": 82,
        "female_topology_quad.glb": 28,
        "male_topology_quad.glb": 28,
    }.get(name)
    if expected_bones is not None:
        assert len(info["meshes"]) == 1 and len(info["skins"][0]["joints"]) == expected_bones, name
        if name.endswith("_topology_quad.glb"):
            assert {"Running", "Walking"} <= {clip["name"] for clip in info["animations"]}, name
            assert len(info["images"]) == 2, name
    else:
        assert {"WearableLeather", "BootCoverage"} <= {n.get("name") for n in info["nodes"]}, name
assert hashlib.sha256((assets/"human_adventurer.glb").read_bytes()).hexdigest() == "119496a7536e41fca167b8f1ce6162883cc37bf8d4db775b4322eb59362aac68"
assert hashlib.sha256((assets/"goblin_warrior.glb").read_bytes()).hexdigest() == "29c21a1c5e1e3bdcd49e99e7cafaf63c466dbfec8b029570e8a13d2e06d2bdcc"
print(f"LEAN_ASSET_CHECK_OK files={len(existing)} assets_bytes={asset_total}",
      "human", (assets/"human_adventurer.glb").stat().st_size,
      "goblin", (assets/"goblin_warrior.glb").stat().st_size)
