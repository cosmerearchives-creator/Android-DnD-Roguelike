"""Append a verified local implementation handoff without rewriting history."""
from pathlib import Path
r=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource")
base = """
## v0.3.217 (2026-11-28 US Eastern) - Imported weapon library, music, hostile raiders
Status: locally implemented and tested; production publishing and physical-device review NOT YET VERIFIED.
User-provided G:/ChatGPT Projects/Forests of Hell/Weapon Import contains 72 named weapons in 37 sheet-aligned categories; source hash review found 70 unique GLBs, two pairs byte-identical. Exact original 70 distinct GLB bytes (1,162,193,988 bytes total), 19-clip animation package GLB (15,943,616 bytes) and supplied Menu Song.mp3/adventure song 1.mp3 copied without compression/downscale/source alteration. Every provided complete 66-bone animation joint map was checked against original female_no_race_base.glb: same full bone count, names, hierarchy and original joint rest transforms; no substitute or new skeleton, maps, poses or clips. Original model PBR material channels remain embedded in GLBs; Godot local extraction produced 179 source maps and 3 from animation pack, 179/179 weapon map import settings compress/mode=0 (lossless) and process/size_limit=0 (no downscale). Whip source explicitly contains scalar PBR material and no texture map; do not invent one.
weapon_manifest.json preserves all 72 named variants and full item-to-source SHA, source family and variant mapping. weapon_catalog.gd lazily attaches existing source mesh to original mixamorig_RightHand BoneAttachment3D without altering GLB bytes; family-based original authored clips are imported in complete 19-clip Weapon namespace following 66-bone gate. Currently inventory Main Hand selection changes the visible equipped weapon and strike clip; new selection UI for individual variants and true ranged-projectile mechanics are not implemented. The 2014 5e rule defaults and existing in-game attack timings/damage movement preserved. The existing catalog requires no new race skeleton.
world enemy auto-spawn replaces Goblin Warrior with Hostile Adventurer on exact original 66-bone user player model; random actual race+subrace profile, skin color, size, ears, hair and beard, source scimitar variant, original walking+upper-body sword slash, 2014 5e Bandit stats (AC12,HP11,scimitar +3,1d6+1), pre-existing 1.5-second test combat cadence. Fire Beetle and Twig Blight preserved. In-world Goblin Warrior spawn disabled (historical bestiary and test code retained to avoid regression). Quest display updated to Forest Raiders, historical save progression key intentionally preserved for compatibility.
ForestLoading persistent music AudioStreamPlayer switches original songs menu -> world -> menu, loops each, volume -26 dB (low). No permanent user volume preference added.
Source 66-bone animation rig test, actual live equipment swap and authored attack, eight generated raiders across five races, original music transitions, no-Goblin spawn and 12 focused legacy+new smokes PASSED. scripts/test_creator_psd_v213.py 17/17 existing regressions PASSED. scripts/verify_weapons_v217.py passed exact SHA/material/clip/source count gate. Local Godot 4.5.1 import complete EXIT0. Existing Godot dummy-renderer/ObjectDB exit warnings remain. The private appearance.cfg restored after regressions, verified same SHA256 D7B460BC15D2DA349474C3CB916E0852C89D8001555853F17F499868BBF9AE51 as original pre-test backup G:/ChatGPT Projects/Forests of Hell/Appearance Backups/appearance-before-v0.3.217-testing.cfg.
USER ASK: Future repeatable fur texture on colored skin is feasible with tiled detail albedo/normal and a masked skin-only shader. No user-supplied fur patch exists in Weapon Import or Songs; DO NOT generate substitute texture, do not claim this feature implemented. Await actual high-resolution fur patch from user, then implement full-resolution repeat on supplied skin UVs/material layers.
Known unverified items: Real Android installed playtest, Windows visual quality, weapon orientation/alignment for each category, texture channels on production export, animation-to-hit timing with projectile weapons (not built), huge 1.16GB source library APK size/budget, automatic release/download manifest validation. Preserve preexisting unrelated modified godot/project.godot and front_menu.tscn and other untracked files. DO NOT stage them.
"""
sections={
"HANDOFF.md":"## RESUME: v0.3.217 release gate\n"+base,
"IMPLEMENTATION_STATUS.md":"## v0.3.217 - implemented and locally tested, publication pending\n"+base,
"ROADMAP.md":"## v0.3.217 weapons/music/raiders milestones and acceptance\n"+base+"Next: verify signed APK/Windows ZIP/update manifests, test on real device. Later: source fur patch => layered tiling and control, weapon variant picker, projectile physics/ranged equipment.\n",
"DESIGN_DECISIONS.md":"## v0.3.217 approved constraints\n"+base,
"ASSET_MANIFEST.md":"## v0.3.217 exact source weapons and audio\n"+base,
"CHANGELOG.md":"## v0.3.217 - candidate local\n"+base,
"KNOWN_ISSUES.md":"## v0.3.217 remaining issues\n"+base,
"TEST_CHECKLIST.md":"## v0.3.217 release acceptance\n"+base,
}
for f,body in sections.items():
    with (r/f).open("a",encoding="utf-8",newline="\n") as handle:
        handle.write("\n\n"+body.strip()+"\n")
docs=r/"docs/weapons-music-raiders-v0.3.217.md"
docs.write_text("# Forests of Hell v0.3.217 - source weapon/audio/raiders\n\n"+base.strip()+"\n",encoding="utf-8")
print("DOC_V217_OK",len(sections),"persistent docs and dedicated topic doc")
