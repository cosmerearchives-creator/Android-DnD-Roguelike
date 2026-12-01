# v0.3.247 — Race-head body skin match and adjustable facial pigments

## Source assets and original quality
- All new 2014 D&D race-head meshes in `res://assets/appearance/heads/races/` were imported as untextured single-primitive geometry with no authored skin, eye or lip textures (female Gith has a single plain material). Previously the runtime simply multiplied their untextured head material by `skin_color`, so head and body had different pigmentation, and eyes/lips had no independent colors.
- Sampled the **original unmodified** female skin from 2,597 UV-albedo vertices on the rear torso and shoulders (median RGB 240,159,114) and the original unmodified male skin from 1,229 rear skin samples (median RGB 253,184,146). The source male body atlas is 4096² and female 2048²; these texture files, all GLBs, rigs, UVs, bones, animations and authored PBR maps remain unchanged.
- `character_appearance.gd` now applies `skin_color * original back-skin baseline` to race-head material instances for matching coloration. This does not resample or downscale source maps or replace any original rig.
- A lightweight **transparent per-instance second pass**, `head_facial_colors.gdshader`, lays eye whites, independently tinted irises/pupils and muted independently tinted lips over geometry. Most heads have source Z-up coordinates, while female Gith source is Y-up; shader accounts for both. This is a procedural visualization for untextured heads, not an exact authored UV face texture or a substitute for true eye meshes.
- The **already-textured original female Goblin head** retains its 2048² derived body-matched albedo, source normal map, metallic/roughness and its independently authored facial appearance. No procedural overlay replaces its source facial details.

## Player controls and save compatibility
- **Appearance > Eye Color** has a live, persisted color picker. **Appearance > Makeup** has a live, persisted Lip Color picker. Defaults are muted green `#69836D` iris and rose `#9B6161` lips; changes are reflected in the creator, player, in-world NPC appearance and inventory wherever the shared appearance system is used.
- The existing `appearance.cfg` adds independent `eye_color` and `lip_color` keys with fallbacks; historical saves remain readable, no existing settings overwritten or migrated in place. Non-racial and original textured head appearance remains reversible.
- Random hostile NPCs inherit those defaults unless supplied a different live appearance dictionary. No character appearance GLB, bone map, body geometry, weapon, combat or other gameplay changes were made.

## Validation
- `head_face_colors_v247_smoke.gd`: **52 race/head/gender combinations**, body baseline × skin tint, facial shader, original gender rig distinction, female Gith axis, live selected color recolors, both UI controls — **PASS** on PC and simulated mobile.
- `race_heads_death_v245_smoke.gd`: 52 race head/fur/death profiles — **PASS** PC and simulated mobile.
- Legacy `head_body_palette_v228_smoke.gd`, `modular_heads_v226_smoke.gd` and `fur_shell_v220_smoke.gd` now clear unrelated developer local race/subrace preferences before validating non-racial legacy features, avoiding false assertions/hangs; all **PASS**. `creator_gender_v225_smoke.gd` and `hostile_races_v217_smoke.gd` **PASS**.
- NVIDIA GTX 1080 Ti OpenGL 3.3 comparison captures privately at `Creator Review/v247_face_human.png`, `v247_face_male_human.png`, `v247_face_gith.png`, `v247_face_human_recolored.png` visibly show head/body color match, blue irises/rose lips and live change to red irises/green lips. These are not edited source textures.
- CI now runs the new 52-profile check on both PC and simulated mobile. Production Android/Windows signed release, updater manifests and real-device visual/FPS are separate verification gates.

## Limitations
- Procedural pigment masks use source geometry coordinates rather than author-painted UVs. Eye and lip placement is an approximation and varies by facial proportions; artist-authored eye geometry, sclera/iris texture masks, and race-specific lip mapping could improve it later. The original female Goblin already has authored textured facial detail and its eye/lip picker is not applied to that textured head.
- 3D rigid heads remain original supplied meshes anchored to original bone without added skeleton or facial animation. Existing neck seam is not fixed by color matching. On-device performance and appearance still require user acceptance.
