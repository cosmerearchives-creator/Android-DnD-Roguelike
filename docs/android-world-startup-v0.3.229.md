# Forests of Hell v0.3.229 — Android world-entry crash mitigation

Date: November 30, 2026. This is a mitigation and diagnostic, NOT a confirmed root-cause fix. The affected Android device is not connected to Stormfather through ADB; no Android logcat, tombstone or low-memory-killer trace was available.

## Observations

- User reports Android game closes when entering the world after the successfully built and published v0.3.228 release. Local Windows Godot 4.5.1 headless world launch exits normally, so this does not reproduce Android-native GPU, memory or driver failures.
- Existing content system mounts six verified PCKs, totaling about 2 GB of compressed content, but that does not imply all bytes reside in memory.
- On old Android world entry, ForestLoading asynchronously prefetched scenery; World._ready began creating player, terrain, HUD, scenery and ground-cover groups while EnemySpawner.setup requested three separate source GLBs. Those concurrent imports create avoidable peak CPU, RAM and GPU load. Cause of reported termination remains unproven.

## Mitigation

- world.gd: keep full player/body, scenery jobs and HUD, but on mobile stop GroundCoverLayer processing until all existing 2.5ms / 8-per-frame forest jobs finish. Resume the original four ground-cover model batches, one per frame. Only after those groups are finished call EnemySpawner.setup and finish the persistent loading overlay. All nine starting enemies, race selection, animations and combat values are unchanged.
- Desktop behavior keeps original immediate enemy initialization and ground cover.
- On Android only, write small checkpoint stages to user://world_startup_diagnostics.cfg: world scene created; terrain and ground cover prepared; player model initialized; scenery placing; ground cover importing; ready.
- front_menu.gd displays an optional note at the top of the Android menu if the previous session failed to reach ready: Previous world load reached: <stage>. This is local-only diagnostic, never uploaded, and does not delete user saves.
- Unmodified: original male/female 82/66 bones and finger joints, user-authored GLBs, source PBR color/normal/metallic/roughness images, all UVs and full resolution, downloadable content packs and reuse rules, existing inventory and fitting saves.

## Verification

- Local test android_world_boot_v229_smoke.gd exercises the non-PC path headlessly, verifies no enemy source requests before scenery and cover, confirms original player and enemy setup after terrain finishes, and verifies the diagnostic reaches ready.
- Regression test set includes enemy spawn count and distance, original terrain/tavern clearance, ground cover, modular goblin head, texture palette, gender switching, and mobile inventory; use isolated APPDATA per test.
- CI .github/workflows/godot-android.yml adds a strict bounded mobile startup regression marker ANDROID_WORLD_BOOT_V229_OK, 90s limit.
- Android runtime correction requires confirmation on the user's handset; if it still closes, reopen and photograph the Previous world load reached note, and obtain an Android crash log if possible. Do not claim root cause or verified resolution until then.
- Existing premodified local files godot/front_menu.tscn, godot/project.godot and godot/asset_pack_installer.gd are not part of this change.

Release candidate: v0.3.229 / versionCode 250.