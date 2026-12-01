# v0.3.251: mobile AI CPU and vegetation streaming budget

## Scope

- The user reports poor Android performance even after v0.3.250's reduced scenery residency; Minimal World works better. Focus on remaining CPU-heavy enemy simulation and vegetation GPU-buffer rebuilding, without modifying source models, the original 2014 D&D rules, texture fidelity, animation bone maps, or desktop presentation.
- `enemy_spawner.gd` maintains all nine initial enemies, the original eighteen-enemy population cap, exact original body meshes/skeletons/weapons, AI and combat stats. On Android/simulated Android only, distant invisible enemies now do their AI/physics work every four physics frames, accumulating elapsed time for timers, cooldowns, animation events and gravity. Nearby visible enemies remain at full-rate updates. When a distant enemy comes back into range, its pending elapsed time is applied.
- `ground_cover_layer.gd` now supports mobile one-chunk stream radius, matching mobile world scenery streaming. Original source variants and deterministic authored placement records are preserved. `set_stream_center` ignores movements that remain within the same 24m chunk, avoiding unnecessary GPU MultiMesh buffer recreation. The desktop keeps the original 3x3 (nine-chunk) vegetation residency.
- `world.gd` activates one-chunk vegetation streaming only on mobile. No Android graphics preset values, original texture resolutions or scene GLB sources are changed.
- `mobile_cpu_budget_v251_smoke.gd` checks all 40 vegetation source variants, a single active cover chunk, zero same-chunk GPU buffer rebuilds, distant chunk eviction and restoration, nearby-enemy full-rate cooldown and four-frame distant-enemy aggregated cooldown. This runs in the production Android workflow.

## Local validation on Stormfather

- Simulated Android: `android_mobile_performance_v236_smoke.gd`, `chunk_streaming_v244_smoke.gd`, `android_world_full_startup_v232_smoke.gd`, `android_post_ready_v234_smoke.gd`, `head_face_colors_v247_smoke.gd`, `world_checkpoint_v235_smoke.gd`, `world_diagnostic_v239_smoke.gd`, `mobile_cpu_budget_v251_smoke.gd`, `phone_quality_v238_smoke.gd`, `hair_scalp_v248_smoke.gd` all passed.
- Desktop: `ground_cover_smoke.gd`, `lean_cast_smoke.gd`, `enemy_spawn_smoke.gd`, `chunk_streaming_v244_smoke.gd` all passed.
- **Important:** these checks are simulated on desktop with headless rendering and cannot establish physical Android FPS, Android GPU limits, memory pressure, thermal behavior, or real-device stability. Android gameplay needs user testing after CI release.
- Keep the user's preexisting local modifications to `godot/front_menu.tscn` and `godot/project.godot` untouched and unstaged.
