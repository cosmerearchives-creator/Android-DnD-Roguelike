# Forests of Hell — first fenced hub prototype (December 6, 2026)

**Evidence-qualified status:** locally implemented and tested in Godot 4.5.1 on Windows; a separate clean preview PCK and matching Windows runner are built and pass startup. This is **not** a released/published gameplay update. Android device performance, full equipment alignment, and player traversal are not verified. Public version remains 0.3.279 / code 300.

## World and navigation

- New scene: `godot/hub_v1.tscn` plus `godot/hub_v1.gd`. Existing four-option main menu's **Enter Hub** now opens this scene, rather than the previous construction dialog. No legacy world scenery is created here.
- Boundary is a **400 × 400** square grid of **5-foot / 1.524 m** cells: **609.6 m** on each side, with edges at ±304.8 m on X/Z. Width=400 is a first-pass assumption; previous discussion established approximately 400 tiles *long*, not necessarily 400 wide.
- The ground is one bounded plane, reusing assistant-generated `generated_ground/grass.png` with a few assistant-generated dirt-path planes. The previously supplied multilayer terrain is excluded from the hub without deleting the original files.
- Boundary fence consists of 1,600 repeatable post-and-two-rail sections (400 per side) rendered through **four MultiMesh instances**, plus four consolidated invisible collision walls. It is a closed perimeter; no terrain, structures or fence sections are generated outside the boundary.
- Orthographic isometric free camera: WASD/arrows move, Shift faster, right/middle mouse drag pans, wheel zooms, touch drag pans and two-finger pinch zooms. A small dark/bronze back button returns to main menu in the integrated project, or exits the standalone clean preview. A walking gameplay pawn or interactions are **not** implemented yet.
- Two buildings only: `BlacksmithWorkshop` near (29,0,-10) and `BlacksmithHouse` near (29,0,11.5), approximate placements for user visual review.

## User asset provenance and integrity

All sources are preserved unchanged in `assets-source/hub_v1/` and at the original Downloads paths. Their SHA-256 hashes and paths are recorded in `assets-source/hub_v1/asset_manifest.json`; the conversions and source dimensions are in `converted_dimensions.json`. No replacement skeleton was generated.

| Role | Source | Integration |
|---|---|---|
| Workshop | `Meshy_AI_The_Blacksmith_s_Hearth_20261206_texture.zip` | Original FBX + albedo, normal, roughness and metallic PNGs preserved; Blender 5.3 derived GLB, about **4.0 × 3.79 × 3.20 m** |
| Blacksmith's house | `Meshy_AI_The_Hearthforge_Inn_20261206_texture.zip` | Original FBX + four full-quality PBR PNGs preserved; derived GLB about **4.6 × 3.37 × 4.28 m** |
| Blacksmith | `Meshy_AI_Ironhide_Minotaur_20261206_animate.glb` | Byte-identical 13,509,420-byte copy; 28 original bones, full original Walking/Running/Heavy_Hammer_Swing source clips, three PBR images |
| Blacksmith weapon | Existing `godot/assets/weapons/maul_1.glb` | Byte-identical copy as `godot/assets/hub_v1/two_handed_maul.glb`, attached to original right-hand bone, in-scene scale 0.83 (source unchanged) |
| Elf's staff | `Meshy_AI_Mindcrystal_Staff_20261206_texture_remesh_quad.glb` | Byte-identical 9,119,492-byte copy, embedded three images; fitted at the existing Vaelith original right-hand bone |
| Elf | Existing original Vaelith GLB | Reuses her original 28-bone source skeleton, no custom new skeleton; stationary sampled original Walking pose in hub |

The minotaur loops an **instance-only duplicate** of the original `Heavy_Hammer_Swing` clip (1.833333 s) as `HubIdle/HammerAtAnvil`. The anvil is procedural, not a missing user model. The weapon grip is attached to his original `mixamorig_RightHand`, and the left-hand source animation is preserved. At the closest of 12 sampled animation frames, the measured approximation of maul head to anvil working face is **0.186 m** at t≈0.458 s. This is a successful initial visual calibration, **not** verified perfect physical contact for the whole motion or a full two-hand IK fit.

**Quality gates:** All five newly imported GLBs use Godot `meshes/generate_lods=false`, `meshes/force_disable_compression=true`, `animation/remove_immutable_tracks=false`. Their extracted textures use `compress/mode=0` and `process/size_limit=0`. The standalone clean preview likewise verifies these settings on all six GLBs and 21 extracted image imports. Original ZIPs, FBXs, all source texture maps, bones and clips remain unchanged.

## Cleanup scope and clean preview

`godot/assets/hub_v1/active_hub_models.json` is the six-model hub allowlist. The hub scene instantiates no old head meshes, legacy enemies, old terrain GLBs or other weapon library models.

For an actual lean local runtime, `scripts/build_clean_hub_preview.py` produces a **separate**, reproducible, 11-source-file Godot project at:

`G:\ChatGPT Projects\Forests of Hell\Hub Prototype\Clean Preview`

Only the six approved models (five hub GLBs plus original Vaelith) and the two generated floor textures are in its resource build; the full original weapon/head libraries are absent. Godot `--export-pack` succeeded: `Forests-of-Hell-Hub-Preview.pck` **102,845,288 bytes**. The matching unmodified 4.5.1 Windows runtime `Forests-of-Hell-Hub-Preview.exe` is **96,584,192 bytes**. Packaged headless startup exits 0. Double-click **`Launch Clean Hub.cmd`**; it isolates APPDATA/LOCALAPPDATA to the preview folder.

**Important unresolved portion of requested cleanup:** The full original main game still contains its older weapon catalog and head/model assets because current character creation, inventory, animation labs, combat arena and legacy scenes depend on them. Deleting those from `godot/assets` before migrating their consumers would break established gameplay. The lean preview excludes them and is safe for incremental additions; physical removal from the main project remains **incomplete**, not represented as completed.

## Test evidence

- PASS `res://tests/hub_v1_smoke.tscn`, exit 0: exact terrain footprint, 1,600 fence instances, four collision boundaries, two buildings, 28 minotaur source bones and all three clips, looped hammering, right-hand maul attachment, Vaelith's original 28-bone rig plus staff, camera/UI.
- PASS `simple_main_menu_local_smoke.tscn`, exit 0: four top-level menu actions and settings.
- PASS `testing_branch_menu_local.tscn`, exit 0: preserved Dev Menu access.
- PASS `origin_character_select_local_smoke.gd`, exit 0: all six original character models retain source bone counts [82, 66, 28, 28, 28, 28]. It still emits previously documented headless renderer/RID cleanup warnings after passing.
- Godot 4.5.1 clean preview import + fidelity reimport **both exit 0**. Clean standalone export-pack **exit 0** and copied PC runtime headless launch **exit 0**.
- Real GPU 1600×900 screenshots saved (code 0) at `G:\ChatGPT Projects\Forests of Hell\Hub Prototype`: `Hub General Preview.png`, `Hub Smithy Close Preview.png`, `Hub Minotaur Close Preview.png`, `Hub Whole Boundary Preview.png`, `Hub East Fence Detail.png`. Visually checked the blacksmith and seamless repeated fence edge, with no ground beyond it.

**Not verified:** physical Android build/device, touch controls on hardware, multiplayer/persistent character movement, combat integration, real collision/contact every animation frame, in-game equipment attachment consistency under all motions, frame-time benchmarks for 1,600 fence sections, or GitHub APK/Windows signed release. No version bump, commit, push or publication was performed during this first local-preview pass.

## Next development

Review the new blacksmith shelter orientation and the full hammer/anvil cycle visually. Then decide whether the clean hub-only resource set becomes the new primary gameplay package and migrate/deactivate the old creation/world consumers safely before physically moving any original archived models out of the main game. The current dedicated hub remains playable as a free-camera prototype only.

### 2026-12-06 — Final local launcher verification [HUB_FINAL_LOCAL_LAUNCH_VERIFIED]
Godot 4.5.1 clean standalone packaged PC executable ran with GL Compatibility renderer, 1600x900, and --quit-after 90: exit0, no script errors. The integrated four-option menu and new hub are available from G:/ChatGPT Projects/Forests of Hell/Hub Prototype/Launch Full Game With Hub.cmd (runs current source with isolated settings). The lean six-model hub-only packaged preview runs from G:/ChatGPT Projects/Forests of Hell/Hub Prototype/Clean Preview/Launch Clean Hub.cmd. IMPORTANT: the older Menu Local Preview PCK predates the hub integration; do not use it to evaluate Enter Hub. No GitHub push, release, APK or full original-game asset deletion. Sources and user settings preserved.

## 2026-12-06 — Gnome movement local revision [GNOME_HUB_WALK_LOCAL_2026_12_06]
SOURCE-CONNECTED/LOCAL-TESTED: godot/hub_v1.gd integrates existing original Unknown Gnome as controllable CharacterBody3D, preserved 28 source bones/hierarchy/rest, all original clips. Gnome walking/Running triggered by movement, idle stationary walking pose (no original idle source). Existing hub enter-menu unchanged. Workshop turned 90° clockwise (now yaw0); placed 5x5m dirt pad. Gnome walks at 3.81m/s, run prototype=7.62m/s, collision with floor/walls, follow camera/free camera. Rebuilt lean PC standalone with 7 original models, fidelity checked 7 GLBs/24 extracted textures. Local packaged Windows startup exit0; source movement, old hub, main menu, dev-menu tests all exit0. NOT COMPLETE: player health/combat/inventory/persistence, gnome source sitting/idle in hub, full animation equipment test, Android device test, publication.
Gnome hub exploration is playable walking only; no class/combat/inventory/save integration. The original source gnome lacks Idle clip, so paused Walking pose serves as stationary idle. Gnome sprint speed 7.62m/s is an unbalanced test preview, not approved D&D rule. Mobile touch controls haven't been device tested, camera clip/occlusion and terrain collider are first-pass. Original full repo retains earlier models for legacy creator dependencies. Standalone PCK is local preview and doesn't include main menu. Godot headless origin/movement checks can emit known resource/RID leak warnings despite exit0. Player movement input manually on Windows not verified.
PASS Godot 4.5.1 hub_v1_smoke.tscn, gnome movement local scene, simple_main_menu_local_smoke.tscn, testing_branch_menu_local.tscn (all exit0). Gnome walk test: source bone count 28, full bone name/parent/rest match, original clips retained, 3.81m traveled in one simulated second, walking/running/idle state, freecam toggle, workshop yaw0, new dirt pad 5x5m. GPU 1600x900 captures result0: Hub Gnome Playable Start.png, Hub Gnome Near Rotated Smithy.png, Hub Gnome Walking.png. Lean preview Godot import exit0, no generated LOD/mesh compression, 7 GLBs+24 lossless/unresized image imports; export-pack exit0; packaged Windows headless launch exit0. Git diff --check exit0. NOT YET: physically walking on Windows, Android touch/performance, full model/equipment animation compat, combat tests.
