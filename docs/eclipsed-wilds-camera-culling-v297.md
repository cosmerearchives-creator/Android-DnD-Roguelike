# Eclipsed Wilds v0.3.297: camera-direction scenery culling

Approved December 9, 2026. The user wants to optimize Eclipsed Wilds first-person rendering before deciding whether to make the whole game first-person only. **Do not remove third-person mode.**

## Implementation

- Existing 9/25/49-sector detailed terrain loading remains completely independent from rendering. All terrain heights, collisions, procedural forest objects, textures, character models and gameplay objects continue to load and persist around the player. Turning the camera does NOT unload or regenerate them.
- Previously each tree species, rock and grass type was packed into one giant **64m-wide MultiMesh per terrain chunk**. Godot could conservatively cull the whole chunk-level batch but not the individual trees within it.
- `godot/procedural_expedition_world.gd` now divides tree, rock and crystal instances into **four 32m spatial cells per species**. Grass, ferns and wildflowers remain one 64m batch each to prevent unnecessary mobile draw-call overhead.
- Every generated instance retains exactly its previous source mesh, material, transform, per-instance tint and wind custom data. No lower-detail tree generation and no drop in overall tree population.
- Camera-aware rendering checks every **0.12 s**, with a conservative field-of-view margin and sphere extent. A first-person/perspective camera culls scenery behind the camera. Orthographic overview leaves directional culling to Godot's own frustum culling. Distance caps for scenery are **trees 175m, rocks/crystals 125m, and small plant batches 60m**, independent of the chosen 9/25/49 terrain loading rings and the 2km background relief.
- Hiding uses `MultiMeshInstance3D.visible`, not deletion. Restoring visibility on turning around does not require procedural generation or physics initialization. Objects within 20m of the camera are protected from directional culling; conservative padding also prevents sharp edge popping.
- Spatial-batch references are released on actual terrain sector unloading. The already-approved 3x3 portal entrance preload, directional shadow optimization, FPS counter, saved grass toggle, terrain distance pause settings and original hub/bounty/story/character assets are unchanged.

## Verification

- `tests/procedural_scenery_culling_v297_smoke_cli.gd` on PC and `tests/mobile_scenery_culling_v297_smoke_cli.gd` in Android simulation verify a camera half-turn changes visibility of hundreds of batch nodes, a reverse turn restores the identical visibility pattern, and terrain chunk residency, physical collision, generated content, shadow flags and original camera control remain intact.
- `tests/mobile_nine_chunk_culling_v297_smoke_cli.gd` simulates the user's **9 terrain chunks + 3D grass OFF** configuration; it verifies 9 retained sectors, 194 or fewer similar-scale scenery batches, actual directional scenery culling and no regeneration after turning.
- `tests/mobile_desktop_visuals_v293_smoke_cli.gd`, `tests/procedural_spawn_shadows_v295_smoke_cli.gd`, `tests/mobile_terrain_fps_pause_v296_smoke_cli.gd` and `tests/procedural_portal_v292_smoke_cli.gd` validate preservation of earlier world/graphics/pause mechanics.
- Godot 4.5.1 Compatibility renderer on Stormfather GeForce GTX 1080 Ti captured actual gameplay screenshots at spawn and arch. The screenshots retain the wooded world and original buildings.
- **Important limitation:** Smaller 32m MultiMesh groups increase draw-node count. They improve culling granularity but the net real-device FPS effect is unknown and may vary by Android graphics driver and camera angle. Continue measuring the existing FPS counter at 9/25/49 with 3D grass off. The spatial visibility test checks CPU-driven switches, **not a measured phone GPU performance improvement**.
- Only report release success after the existing local signed Android/Windows publishing coordinator reaches `PUBLISHED_VERIFIED`, with asset size, hosted manifest and source checks.
