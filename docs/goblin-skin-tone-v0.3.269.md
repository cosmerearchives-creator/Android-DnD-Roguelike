# v0.3.269 — Textured Goblin and body skin-tone synchronization

## Reported issue and expected behavior
The Android creator showed an olive-green Goblin head over the peach-colored body, and choosing another of the six Goblin race colors appeared to do nothing. The physical 28-bone quad body and dedicated textured Goblin head were the original user-supplied meshes with incompatible baked base skin pigments.

Selecting any Goblin race swatch from Race (or Appearance > Skin Tone) must update the same chosen color on head and body, including custom color selections, with cloth, eyes, brows, lips, PBR normals, materials and original source quality unchanged. Settings must persist. Full body and rigid head asset/skeleton compatibility remains mandatory.

## Source changes
- Race profile color swatches are now selectable Buttons, named RaceSkinSlot0–5, driving one stored `skin_slot` and `skin_color` through existing Godot appearance settings. The existing Appearance skin palette and custom ColorPicker remain supported.
- Source quad (28-bone) body uses peach skin baked into a source atlas; the supplied textured Goblin face uses a green/olive atlas. The existing color multiplier alone could not match both. The shared original skin-marking overlay now optionally operates as a **skin-only tint/mask shader** for the textured Goblin quad character. It derives tonal variation from source texture, uses separate measured original color references for the body and Goblin skin, preserves original clothing/face detail via texture-based skin masking, and updates its uniform on every color change.
- The same shader renders existing markings where enabled. No new shader image, material bake, GLB/FBX mesh, skeleton, bone, supplied animation, texture size, or compressed texture was introduced. Original albedo, normal, metallic/roughness maps remain on their original materials. For this textured Goblin only, base material factors are neutralized so fabric and eye/lip pigment aren't doubly tinted. Other race and older 66/82-bone skin-pattern/fur paths retain the earlier behavior.
- Both female and male original 28-bone Goblin avatar paths are tested, and the original supplied head textures and complete original 28-bone maps remain unchanged. No synthetic skeleton or missing bone-map workaround.

## Test evidence
Local Godot 4.5.1 strict smoke tests PASS: `GOBLIN_SKIN_TONE_V269_OK` (race and appearance UI + save persistence), `GOBLIN_QUAD_SKIN_V269_OK` (original GLTF 28-bone body and textured Goblin source), `GOBLIN_RUNTIME_V269_OK errors=0` (full `AP.apply` pipeline for both female/male heads, PBR/original bone maps, selected color changes, no double-pass), and older `WRIST_PAN_SKIN_V223_OK`, `HEAD_BODY_PALETTE_V228_OK`, `HEAD_FACE_COLORS_V247_OK`, `HEAD_FUR_V254_OK`, `RACE_V215_SMOKE_OK`.
Tests isolated to dedicated APPDATA/LOCALAPPDATA; no existing local player save was replaced.
Old `ear_appearance_smoke.gd` and `appearance_v214_ui_smoke.gd` report stale 66-bone and earlier creator visual expectations, even in fresh isolated profiles; they are not release workflow gates and no unrelated geometry or previous visual styling was altered to satisfy those obsolete assertions.

## Remaining gates
Production Godot 4.5.1 import, Android/Windows package, signing, updater/content manifest checks and physical Android face/body pixel-level match need independent verification. Runtime material and original PBR references were verified locally; headless tests cannot prove physical screen color accuracy, eye masking or UV continuity. If physical device skin tone still diverges, use a device screenshot to tune the shader mask without changing original textures. Do not re-download unchanged large content packs.

v0.3.269 / Android code 290.
