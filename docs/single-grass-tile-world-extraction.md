# Single grass tiles and first world extraction — 2026-12-07

## Implemented and locally tested

The former separate StreamedFoliage/foliage_clearance renderer was removed. Source copies are retained in the local QA directory, outside runtime. A 6x6 metre ground tile now contains both its base and upright grass geometry in a single ArrayMesh surface and material. Desktop uses 900 tufts, three triangular blades each, with heights approximately 11–32cm. The original imported grass model and textures remain unchanged on disk. No bending simulation, physics bodies or character-rig changes were added.

GroundTileStream owns tile construction, batching, streaming, quality selection and grass-only character visibility. Near tiles use the combined mesh; distant tiles use the same flat footprint. The two batches occupy disjoint tile positions, so there is one ground layer at every location. This retains distant ground coverage while avoiding full-world blade geometry. Blade density and range follow existing phone presets. Performance, Balanced and Quality use grass; Super Performance and Ultra Performance use flat tiles. PC uses grass.

The existing six-biome atlas/map/blending remain world-coordinate based. Forest blades appear on grass and moss. Hub terrain reuses the existing full-resolution grass texture. The previous broad hub/arena base mesh is hidden when the integrated renderer is active. Hub paths and important work areas suppress blades using the tile shader.

Character priority is a screen-projected conservative body envelope. Only blades in front of the player are discarded where they would overlap that envelope. Ground remains, normal object/wall depth testing remains, and grass behind the character is retained. This can leave a small clearance margin around the character. It is not physics, grass bending or a global through-walls character effect. Graphics captures compared priority on/off and confirmed clear feet among dense grass.

World code decreased from 5,038 to 4,825 lines, a net reduction of 213. New world_targeting_controller.gd owns target candidates/cycling, Q press/hold routing, red-ring/label construction and updates, QT/Hold/Tactical orchestration, confirmation validation and camera restoration. Existing world methods remain thin delegation points to preserve callers and tests; gameplay action/cost/spell resolution remain in world.gd. New ground_tile_stream.gd owns ground rendering. This is the first extraction, not a claim that the full world refactor is finished.

## Validation

- Final Godot 4.5.1 headless editor/import completed without parse/missing-resource errors (final-import.log).
- Updated continuation integration passed headless and NVIDIA GTX 1080 Ti graphics: targeting, Q cycles/death handling, QT/camera restore, hotkeys/preferences, VFX, original Minotaur fitting, portal walking and new grass-quality gates. Logs are in the sibling Continuation directory: grass-refactor-headless.log and grass-refactor-gpu.log; both contain CONTINUATION_RESULT failures=[].
- Single-tile GPU coverage test passed: one surface, 900 tufts, no stretching, no overlapping tile positions and complete 1,444-tile coverage through multiple movement positions. tile-quality-gpu.log records GRASS_TILE_QUALITY_PASS. Dummy/headless MultiMesh transform readback is unusable; headless quality/geometry gates pass separately and explicitly skip GPU readback. Earlier failed readback attempts are retained as diagnostic logs, not counted as successful tests.
- Six-biome atlas, map topology, blending persistence and scenery partition smoke passed (biome-final.log). Updated its stale 420-placements assertion to respect the already-existing center exclusions and verify all actual placements remain in chunk partitions. Authored scenery generation code was unchanged by this pass.
- Full hub graphics capture passed with original 28-bone player rig; visible grass and clear paths/work areas. final-visual.log records GRASS_VISUAL_PASS. Observed scene totals at one capture: 779,785 rendered primitives and 98 draw calls for the entire hub, not a device performance benchmark.
- New packaged full game passed menu -> creator -> hub -> inventory -> eight normal dummy hits -> menu -> saved hub. package-final.log records RESTORED_GAMEPLAY_PASS and exit 0. Existing shutdown ObjectDB/RID/resource warnings remain.
- git diff --check passed for affected tracked runtime and current terrain tests.

## Local build and limitations

Full launcher: C:/Users/thebl/Documents/ChatGPT/Android DnD Roguelike/Forests of Hell - Full Local PC Build/Play Forests of Hell.cmd
New package: Single Grass Tile Update. Existing Playtest Profile and previous packages retained. New PCK 648001448 bytes, SHA256 5EC958FF841091F3361926BB2F64B6D8862B1BAD4F8F41AAEE4ED50A354FB209. Compatible existing EXE reused unchanged.

Physical Android FPS/thermal/memory acceptance and extensive first-person/extreme-camera character-clearance review remain unverified. Original missing testing-cleric casting clip and inherited exit resource warnings remain open. Historical numbered tests that assume terrain_chunk_mesh in world.gd are superseded for this extraction by the current integrated-tile and continuation tests; those legacy fixtures were not all migrated or run.

No commit, push, updater release or public version bump was made in this pass. Branch/main HEAD d20db71 and version 0.3.280/build301 remain. Substantial pre-existing unpublished work is still present. The discussed GitHub/updater migration needs to reconcile that baseline before publishing it.

## Next focused handoff

Future passes should reduce world.gd, one responsibility per pass, without adding unrelated features. Read docs/world-refactor-handoff.md first. Preserve supplied models, all original rigs/bones/clips/maps/materials and current saves/controls. Keep gameplay validation separate from physical-device/release verification.
