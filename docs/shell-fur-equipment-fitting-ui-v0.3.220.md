# v0.3.220 — True shell fur, equipment fitting, inventory styling

## Scope and verified original sources
The user authorized Publishing all three features. The source rig is the unchanged original user-supplied female_no_race_base.glb Skeleton3D with 66 bones and original bind/rest maps. All animations in weapon_animations/animation_package.glb and 72 named weapon entries/70 unique GLBs remain unmodified. No skeleton was generated or substituted.

Two user-supplied original masks were copied byte-identically to assets-source/fur and godot/assets/appearance:
- Bugbear_Fur_Shell_Mask.png, 1254x1254 RGBA, 4,027,504 bytes, SHA256 d8272b789abfca9d83d3669eeea3e18b8cb2ca3aed42a892d03f1d7bc2e1ec80
- Bugbear_Fur_Undercoat_Mask.png, 1254x1254 RGBA, 3,974,265 bytes, SHA256 cf288f4fbb598c8ac2d3fcb672fa034f3c482c6242255f075d83f85401c933da
IMPORTANT: supplied PNGs are 1254, not the originally requested 2048 pixels. No scaling/transcoding/compression has been done. Import settings compress/mode=0 and process/size_limit=0. Source files have nonmatching edges; the shader uses mirrored UV wrapping, never pixel edits.

## Shell implementation
The fur_shell_renderer.gd reuses the original body Mesh, Skin and Skeleton3D in 5 undercoat and 3 guard-hair displaced shell layers, with fur_shell_layer.gdshader. Character appearance persists independent undercoat length (default .014, maximum .09), density (default .65), guard length (default .035, max .14), guard density (default .5), plus all existing tint, tiling and normal depth. Skin Tone panel scroll supports the four new sliders. Legacy fur disabled remains default. Masked fur uses source skin texture to exclude clothing, but body-region results need device visual review. Eight shells increase fill cost; physical Android FPS remains unverified. No physically simulated individual hair or swaying.

## Equipment fitting room
New menu entry and dedicated equipment_fitting_room scene use the original 66-bone user rig and 37 weapon categories with every supplied GLB variant. Main Hand/Off Hand/Two Handed, XYZ/Pitch/Yaw/Roll/Scale, compatible original animation picker, play/pause/replay/scrub/frame-step, per-weapon/per-clip speed 0.1–3.0, race visual preset and height/frame/weight preview, mirror grip/copy to next variant. Fitting profiles in user://weapon_fits.cfg apply to BoneAttachment3D for player and hostile adventurer and to clip playback without changing combat timing. Export to user://weapon_fit_export.json for a later reviewed release default file; bundled weapon_fit_defaults.json is currently empty because the user has not yet manually fitted each weapon. A developer-local fitting does NOT automatically publish to other installations. Two-handed animation has only the original primary hand bone; secondary-hand IK/grip remains unimplemented pending compatible supplied assets and validation. Race preview uses existing base body; no new race rig fabricated.

## Inventory
Removed bright orange active-state sprites; selected and pressed equipment and item slots now share muted bronze textures and borders. Empty slots remain empty. Original tabs, 15 equipment slots, stats, selection, source-model previews/missing-image indicators, pause and item interactions unchanged.

## Evidence and outstanding gates
Local scripts verify original source hash, dimensions and import settings. Godot rig+shell+creator+fitting+inventory smokes passed; 17 gameplay/integration and 17 creator/PC regression checks passed. NVIDIA GTX1080Ti/OpenGL3 screenshots at G:/ChatGPT Projects/Forests of Hell/Creator Review/fur_shell_v220_comparison.png, inventory_glow_v220.png, equipment_fitting_room_v220.png rendered. Fur screenshot must be regenerated after final mirrored wrap adjustment. Headless dummy renderer still emits older Parameter material is null cleanup errors, real GPU successful. User appearance.cfg restored exact SHA256 D9D863C68B2DEE27CC424F12C6F240581EEDC11D358CBBED063807AC638A0FC4; unrelated source worktree files preserved.
Publication status: SOURCE IMPLEMENTED / LOCAL TESTED / PRODUCTION BUILD PENDING. Must confirm GitHub stable v0.3.220, signed APK, Windows ZIP, all 12 packs, public updater/content manifests hashes, and physical device tests separately.


## v0.3.220 animation-rate preview regression gate
v0.3.220 prepublication fix: corrected fitting-room preview animation speed to use the AnimationPlayer speed_scale exactly once (play custom_speed=1). A new smoke assertion verifies selecting 1.50x produces get_playing_speed()=1.50, not 2.25. Existing actual player/NPC rate multiplier and combat cooldown were already correct. Change is bundled in the same source version 0.3.220/code241 and original prepublication build is automatically cancelled by concurrency.cancel-in-progress.
