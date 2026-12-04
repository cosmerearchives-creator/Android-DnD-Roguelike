# Forests of Hell v0.3.277 — six generic connected ground materials

Date: 2026-12-04. User-authorized replacement of visually unsatisfactory legacy terrain tiles and all runtime ground-cover layers with a lightweight generic, seamless six-biome system. Implementation source is local; signed production publication must be verified separately.

## Source and world coverage

- Six NEW original lossless 512x512 PNG albedo tiles: `godot/generated_ground/{grass,dirt,leaves,moss,mud,rocky}.png`. These are procedural author-created replacement textures, not lossy or rescaled derivatives of user-supplied materials.
- Each biome has a separate 1024x768 PNG sprite sheet with all 47 valid eight-neighbor blob connection patterns, based on 128x128 tiles. Shared `47_blob_connection_masks.png` and documented bit/index layout in `terrain_atlas_manifest.json`.
- A separate 1560x1040 six-biome 3-by-2 material atlas has four-pixel gutters. `terrain_ground.gdshader` uses this atlas at runtime, interpolating four neighboring biome samples across warped, adjustable edges. The 47-sprite sheets are provided as reusable authored tilemaps; they are NOT instantiated by the runtime shader.
- `terrain_layer.gd` builds a deterministic 146x146 complete biome map on 1.524 m / 5-foot cells, with every pixel assigned one of six kinds, filling the legacy holes. `world.gd` retains nine-by-nine locally streamed MultiMesh terrain planes over the existing 220-meter collision ground and preserves 420 deterministic scenery placements.
- Old `ground_cover_layer.gd`/vegetation groups and legacy terrain materials are no longer instantiated or referenced by the active forest world. Their historical source files remain untouched in the repository/content packs to preserve provenance and avoid triggering re-downloads of unchanged packs. No user's GLBs, skeletons, bone maps, animations or full-resolution source textures were edited or compressed.
- `scripts/generate_generic_ground_v277.py` can reproduce the generated PNGs/manifest with Python/Pillow; do not run any historical skeleton, rig or lossy texture scripts.

## Validation

- Godot 4.5.1 native headless: `GENERIC_GROUND_V277_OK` on PC and simulated Android (all six kinds, 47 tile sheets, atlas, 21,316 cells, full coverage, shader binding, persistence, world legacy-cover removal and preserved scenery count).
- `CHUNK_STREAMING_V244_OK`, `ANDROID_WORLD_BOOT_V229_OK`, `ANDROID_WORLD_FULL_V232_OK`, `ANDROID_MOBILE_PERFORMANCE_V236_OK`, `PHONE_QUALITY_V238_OK`, `SUPER_PERFORMANCE_V252_OK`, `ULTRA_LOADING_V253_OK`; simulated Android configurations used `FOH_TEST_MOBILE_STARTUP=1` where required.
- `TERRAIN_TAVERN_SMOKE_OK`, `TAVERN_TALL_CHARACTER_DOORWAY_CLEAR`, `WORLD_DIAGNOSTIC_V239_OK` (all six simulated mobile modes, after removing stale legacy-cover assertions), `CREATOR_PROFICIENCY_NAV_V276_PASS` on PC and simulated Android. Existing Godot dummy-renderer cleanup resource warnings and creator null-material diagnostic occur despite successful exit codes and pass markers.
- Early incorrectly configured test batch lacked Android simulation, so failures of quality/super/ultra tests were runner errors; corrected isolated Android suite passed. A desktop-mode run of Android diagnostic hit a 110-second timeout; the CI-equivalent simulated Android run passed all six modes and exited 0 in 21 seconds.
- Physical Android graphics/FPS/crash checks, actual PC seamless-edge visual approval, production CI and public APK/Windows ZIP/update manifests are **not yet verified in this source record**. Headless tests do not prove terrain aesthetics or phone performance.

## Scope and follow-ups

Keep minimal-combat arena's existing cheap floor unchanged. No original source asset deletions and no automatic pack redownload. The 47-blob PNG sheets are intentionally future-compatible authoring resources, not a 47-way engine TileMapLayer. Revisit biome appearance only after PC/Android rendered screenshots and actual mobile FPS/memory comparison. Release number: v0.3.277, versionCode 298; verify signed binaries and re-used pack hashes before changing release status.

### Follow-up: mandatory CPU-budget test migration

`mobile_cpu_budget_v251_smoke.gd` originally instantiated retired ground-cover rendering and assumed there could be no foliage 100m from spawn. The old component now sees the expanded 146x146 terrain bounds, so the obsolete fixture failed with `Distant cover batches were not freed` (not an active-game foliage failure). Migrated the test to instantiate the current world and assert a six-type terrain map, 81 streamed ground instances and no legacy cover node. Preserved enemy-AI distant/near timing assertions verbatim. Godot 4.5.1 simulated Android: `MOBILE_CPU_BUDGET_V251_OK ground_types=6 ground_buffer=81 legacy_cover=0 distant_ai_interval=4`, exit 0.
