# Forests of Hell — validation and release checklist
Each item must be marked PASS / FAIL / NOT RUN with command, device, version and evidence before claiming a release complete. This documentation-only audit did **not** run game smoke tests.

## Before editing
- [ ] Read `AGENTS.md` and `HANDOFF.md`; inspect `git status`, `git log`, current `version.properties`.
- [ ] Confirm feature is not already implemented; record acceptance criteria and dependencies.
- [ ] Confirm **appropriate user-provided** skeleton exists and is fully compatible; **STOP ALL DEVELOPMENT** if missing/incompatible/incomplete.
- [ ] Import **all** bone maps and verify every name/hierarchy/track; no omissions.
- [ ] Compare every source texture/map to final Godot import (size, channels, fidelity); no unapproved compression/downscale.
- [ ] Preserve user originals, unrelated files and all pre-existing untracked assets.

## Code/assets and gameplay
- [ ] Validate engine parses scripts and scenes, imports GLBs and maps skeletons/animations correctly.
- [ ] Run applicable Godot smoke scripts in `godot/tests/`: `lean_cast_smoke.gd`, `inventory_smoke.gd`, `inventory_tabs_smoke.gd`, `enemy_spawn_smoke.gd`, `pc_platform_smoke.gd`, `pc_update_smoke.gd` (PC flags/environment as required).
- [ ] Run applicable model validation tooling only if it complies with the user-provided skeleton/texture gates.
- [ ] Check affected combat, enemy spawn/facing, inventory tabs/equipment, races/lighting, clock, save state, front menu and control regressions.
- [ ] PC real-render test: uncaptured/captured mouse, menu transitions, F11/windowed/maximized, forest loading/progress, updater install and version.
- [ ] Android device: portrait/full-screen/input, visual fidelity, frame times, safe install/update/downgrade and persistent saves.
- [ ] Record exceptions, deferred device tests and known mismatches in `KNOWN_ISSUES.md`.

## Publishing
- [ ] Only intended tracked files staged; unrelated/untracked local work left alone.
- [ ] Gameplay version incremented and synchronized; docs-only changes need no new APK.
- [ ] Push to existing `main`; validate remote HEAD.
- [ ] Verify CI result, signed APK/app ID/signature, Windows ZIP, updater manifest and download URLs where relevant.
- [ ] Update `CHANGELOG.md`, `IMPLEMENTATION_STATUS.md`, `ASSET_MANIFEST.md`, `ROADMAP.md`, `HANDOFF.md`.
- [ ] Final user report includes completed/not completed, tests, version, commit, actual publication and links.

Example local smoke (Windows PowerShell, with Godot on PATH): `godot --headless --path godot --script res://tests/inventory_tabs_smoke.gd`. Some PC tests require `FOH_TEST_PC=1`; consult their script and workflow before invocation.

## v0.3.190 targeted test evidence — 2026-11-27, Stormfather
- PASS: Original male GLB SHA256 intact; 84 matching skinned bone names and parent relationships, exported rest-transform error less than 0.000005 model units.
- PASS: Male armor GLB retains all four original leather PBR material values. Three extracted male image companions are byte-identical to the original male texture source images; base GLB binary and original Running clip preserved in combined asset.
- PASS: Blender 5.3 combined asset import: 2 skinned meshes on one original 84-bone skeleton; front, rear, gameplay and Running previews produced.
- PASS: Godot 4.5.1 headless editor import and `godot/tests/male_leather_armor_smoke.gd`: 84 bones, 2 skinned meshes, shared animation 65 mapped bones/40 clips, leather armor inventory preview loaded.
- PASS: `inventory_smoke.gd` (1280/1536), `inventory_tabs_smoke.gd` (1280/1536), and `pc_platform_smoke.gd` (`FOH_TEST_PC=1`), including PC first-person/camera checks.
- NOT RUN: actual Windows/Android visual game playthrough and runtime FPS profiling. Android SDK build-tools path warning appeared during local Godot editor startup. PC-platform smoke logged RID leakage warnings on shutdown.
- PENDING: verify remote `main` push, signed Android APK, PC ZIP and updater manifest, then record confirmed release URLs.


## v0.3.191 environment evidence — 2026-11-27, Stormfather
PASS `python scripts/verify_terrain_import.py`: all 7 terrain/tavern GLBs validated, 5 original ground and the tavern source GLB SHA256 verified, all 23 full-resolution extracted image bytes equal embedded original bytes; grass source hash in derivative verified; all 4 material map roles kept.
PASS Blender 5.3 import/measure and original tavern arch cross-section probe. PASS Godot 4.5.1 editor import, actual PC OpenGL 3.3 NVIDIA GTX1080Ti graphical scene screenshot at 1280×720 (see `Tavern Review\godot-tavern-and-ground.png`).
PASS nine headless scripted tests with exit=0: terrain_tavern_smoke, terrain_tavern_physics, lean_cast_smoke, enemy_spawn_smoke, inventory_smoke, inventory_tabs_smoke, male_leather_armor_smoke, pc_update_smoke, pc_platform_smoke (with FOH_TEST_PC=1). Physics test sampled ten doorway approach locations using an 8-foot tall capsule and 2.1m entrance gap. 530 terrain cells in 6 batches.
NOT RUN: on-device Android render and sustained FPS/memory, signed release install and auto-update, full biome seamless transitions, NPC tavern interactions. LIMITATION: Godot4.5.1 normal headless main-scene boot logged dummy renderer/resource preload errors; graphical main menu launch was successful. Verify GitHub 4.4.1 CI separately.


## v0.3.192 acceptance/regression tests
- Run 2014 5e and equipment UI suites, terrain source hash/texture gate and tavern entry with tall capsule; original character rigs/skeletons unchanged.
- inventory_pause_and_blend_smoke.gd: 15 slots, 6 full terrains+underlays, 0-30in slider saved to disk, modal pausing and resume, Materials tab interaction while paused.
- display_camera_persistence_smoke.gd: saved fullscreen/window geometry and camera perspective/zoom to user config; check F11 and gameplay perspective live.
- PC visual review: actual Godot screenshot exports of all four tabs and tavern/ground; live source GLBs render without shader error. Android real-device FPS/scale check still outstanding.

## v0.3.193 QA acceptance
- Run python scripts/verify_ground_cover_import.py: 4 unmodified source checksums when local Review available, 4 derivative model collections, 48 names, all original 2048px image hashes and PBR count unchanged, zero skeletons.
- Run Godot tests/ground_cover_smoke.gd: 40 3D MultiMesh variants, 1,666 placements in six biome types, 2048px imported albedo textures, model origins on floor, narrow material edge shader present. Confirm PC 1600x900 screenshot in Ground Cover Review. Crosscheck current 2014 5e player/enemy/inventory/PC regression suite.
- Verify CI Godot4.4.1 Linux imports, Android and Windows exports, original production APK signature, updater JSON manifests and release assets. Real-device visual/performance still outstanding.

## v0.3.194 verification
- Run Godot tests/inventory_desktop_layout_smoke.gd with FOH_TEST_PC=1: 1600x900 landscape region ordering, no slot overflow, 15 equipment slots, 4 tabs with filters, 10 required custom artwork assets; CI gate. Run portrait inventory_smoke and inventory_tabs_smoke at 720x1280/1536. Run inventory_pause_and_blend_smoke with HUD now asserted hidden/open and visible/closed. Run male armor, character camera, PC updater, terrain, ground cover, enemy and lean cast regression tests unchanged.
- Visual inspection four latest 1600x900 real Godot images in G:/ChatGPT Projects/Forests of Hell/Inventory Review against user originals; no fake screenshots. Verify Android/Windows exports and real signer + updater assets in GitHub release after commit. Android manual UI/performance still needed.

## v0.3.195 release tests
- Verify actual Windows Godot 1600×900 screenshots of four tabs with new panel assets and rectangular controls. Test `inventory_desktop_layout_smoke.gd` with FOH_TEST_PC=1, including 15 slots, tab navigation, Chain Mail Body vs Cloak, Longsword Main Hand vs Body and selected item frame. Portrait inventory_smoke and inventory_tabs_smoke must run without FOH_TEST_PC. Run pause/HUD, camera, male rig armor, terrain/tavern, ground-cover, enemy, casting and PC updater regression. CI signer/Windows/Android updater manifests and actual release assets must be verified after main push. Android on-device review still pending.

## v0.3.196 Equipment source-art review and regression
- SHA/crop fidelity: run python scripts/verify_approved_equipment_art.py (original byte-exact 1280×1229; six exact source crops; 15th slot source-derived; Godot texture lossless/no size limit). CI asserts source hash. 1600×900 OpenGL screenshot equipment.png must show actual artwork and 3D player, no duplicated gold generated borders, and 15 click slots. Inventory desktop smoke asserts all 15 controls, 4 tabs, artwork panels correctly fitted and Chain Mail Body/Longsword Main Hand logic; mobile portrait inventory and tabs, inventory pause/HUD restoration, camera/display persistence, male GLB armor, terrain/tavern/physics, ground clutter, enemy, lean cast, updater and PC controls must pass. CI signed APK, Windows ZIP, updater JSON and app identity verification required. Android on-device visual still pending.

## v0.3.201 — playable goblin and modular equipment

Verified the approved proof of concept in the desktop preview. Automated checks passed for goblin motion, equipment toggle, creator preview, phone inventory at 1280 and 1536 pixels, desktop inventory, and terrain. Physical Android installation and on-device visual review are outstanding.

## v0.3.202 local release candidate

The user-supplied Female No Race Base is the only playable character. Height, frame width and body depth are saved and available in the creator. Experimental weight and muscle sliders were removed. Existing character selections resolve to the sole playable model. The female base is unarmored and contains its original 66 joints and ten source animation clips. Creator, saved scale, PC controls, inventory and terrain headless checks passed. Physical device and equipment fit verification remain outstanding.

## v0.3.204 creator scale correction candidate
- Replaced contaminated cropped UI composites with clean source-derived nine-slice panels/buttons and slider textures. Original 1900x1900 and 1673x940 source images unchanged. Local Godot4.5.1 tests creator_workshop_smoke and creator_v204_scale_smoke pass. Release and physical screenshot QA pending. See docs/creator-scale-v0.3.204.md.

## v0.3.205 creator validation
PASS (Godot4.5.1 local): creator_workshop_smoke, creator_v204_scale_smoke, character_appearance_smoke, creator_v205_ui_smoke, and updated creator_preview_smoke (validates actual dedicated scene/hair size/zoom/cleanup). PASS: actual OpenGL 1673x940 desktop screenshot under Creator Review; original source SHA. CI gate: Android/Windows build, signatures and update manifests; device portrait/landscape usability remains to be checked.

## v0.3.205 publication verification — 2026-11-28
GitHub Actions run 46163037849 completed SUCCESS, including production signing and stable release publication. Release v0.3.205 targets d5a5f4043a08780214c12c885a50cfda55f87ef2. Verified public Android APK (540573185 bytes), Windows x64 ZIP (544121874 bytes), and both live updater manifests at /releases/latest/download/{update.json,windows-update.json}: versionCode 226, versionName 0.3.205, matching release download URLs and SHA-256 digests. Android manifest SHA d5d78ce51abc587981918c7027f62631e94d3a1f3b6341ebd72ce34607d83acf; Windows manifest SHA bd64bd7de555672e09fa9a176f71138e7d184f6c528310ebaec7024ef83039ea. On-device visual/UI operation remains unverified.

## v0.3.206 creator accessory gates
- PASS: Godot 4.5.1 creator_workshop_smoke, creator_v204_scale_smoke (now seven frames for dedicated category panel), creator_v205_ui_smoke, creator_preview_smoke (explicit 1.0 baseline hair size / no beard), character_appearance_smoke, appearance_head_fit_smoke (all supplied variants, 66 original bone names/parents, bone rotation lock, AABB top fit, offsets), appearance_xyz_ui_smoke (Hair/Beard panels, nudge, save/reload, reset), inventory_desktop_layout_smoke (FOH_TEST_PC=1), inventory_pause_and_blend_smoke, display_camera_persistence_smoke: 10/10 passed.
- PASS: actual Godot OpenGL screenshots for Wavy, Short, Braid, Full Beard reviewed in Creator Review. Original playable model, hair/beard GLBs, original source UI assets and textures unchanged.
- Required remaining: stable signed Android/Windows release and both public update manifests; physical phone/PC UI/animation validation.

## v0.3.206 publication verification — 2026-11-28
GitHub Actions run 46165658216 (Godot Android and Windows) completed SUCCESS. The production signing identity passed the existing release signature verification, and stable release v0.3.206 targets source commit d9033a5ea3dd2429080ff08c500fc28fb2760bbd. Verified public APK Android-DnD-Roguelike.apk size 540581920 bytes SHA256 e95625c6ae8e63dca77dbdda9b7ef53382e2c05ea2d9bcf382b89249a2759969; Windows ZIP Forests-of-Hell-Windows-x64.zip size 544131935 bytes SHA256 44cdfbc5d8343656fc258512de41b1fc0872a275899af368dc41c26e9018f024. Verified public latest/download/update.json and latest/download/windows-update.json: versionCode 227, versionName 0.3.206, exact release download URLs and matching APK/ZIP SHA256 checksums. All 10 local Godot 4.5.1 creator/inventory tests passed. Visual check on physical Android device remains unverified; rigid unrigged hair strands have no independent deformation.

## v0.3.207 style switching release gate
- PASS Godot4.5.1 headless tests 11/11: creator_workshop_smoke, creator_v204_scale_smoke, creator_v205_ui_smoke, creator_preview_smoke, character_appearance_smoke, appearance_head_fit_smoke, appearance_xyz_ui_smoke, new appearance_style_switch_smoke, inventory_desktop_layout_smoke (FOH_TEST_PC=1), inventory_pause_and_blend_smoke, display_camera_persistence_smoke.
- New style-switch test asserts exact Wavy 1.90 and (-0.03,+0.03,+0.01) values, Short/Braid default 1.00/zero XYZ, same head attachment and head-level world Y before any frame delay, restores Wavy, then stores distinct Short 1.25/+0.02 X while preserving Wavy, verifies ConfigFile save/reload and UI labels.
- PASS actual Godot OpenGL 1673x940 screenshots reviewed for each switch. Required before user-device acceptance: verify Android signature/install, Windows release, both latest updater manifests, physical mobile screen/animation.

## v0.3.207 publication verification — 2026-11-28
GitHub Actions Godot Android and Windows workflow run 46169088954 completed SUCCESS, including production signing/identity verification and stable release publication. Release v0.3.207 targets source commit ae74b31d604c80c733c1b014f610fbbdb0e4cdb7. Verified public Android-DnD-Roguelike.apk size 540590301 bytes SHA256 cef2fe3d8a205b551a37dbe9a2d3aac2f3bc16f96135271e72f51784a48063c8 and Windows ZIP Forests-of-Hell-Windows-x64.zip size 544138520 bytes SHA256 a6a9d46144a1c788649a02d3362bdae00872f1bc868f063f7a02ebae48ca6512. Verified both live /releases/latest/download/update.json and /releases/latest/download/windows-update.json return versionCode 228, versionName 0.3.207, matching exact public release URLs and checksums. Local Godot4.5.1 11/11 regression smokes and 1673x940 GPU screenshots passed. Physical Android device/touch and walking hair behavior remain unverified; supplied hair is static and rigidly follows the real head bone. No original skeleton, bone maps, animations, texture quality or source GLBs changed.

## v0.3.208 hair color regression
- PASS: hair_color_smoke asserts swatches/custom picker, instant material tint, original source material untouched, per-style color carryover, save/reload and unchanged head position.
- PASS: 10 creator/appearance/inventory layout and camera smokes (creator_workshop, creator_v204_scale, creator_v205_ui, creator_preview, character_appearance, appearance_head_fit, appearance_xyz_ui, appearance_style_switch, hair_color, inventory_desktop_layout, display_camera_persistence = 11 total).
- PARTIAL: inventory_pause_and_blend_smoke emitted success marker but headless dummy renderer cleanup errors. Android physical/device acceptance pending.

## v0.3.209 hair color layout regressions`n- PASS: creator/appearance/hair/fit/style/color/inventory desktop/display camera smokes (11 clean). New hair-color smoke asserts preset names, list count, inline widget bounds, custom picker, persistence and material isolation.`n- PARTIAL: inventory_pause_and_blend_smoke emits expected pass marker but also dummy renderer null material/leaked RIDs errors at exit; Windows/Android render/device review outstanding.`n
## v0.3.210 updater verification
- PASS: scripts/test_windows_update_installer.py on Stormfather/Windows: use a real exclusive OS handle on a temporary fake Forests-of-Hell-PC.exe, assert timeout/nonzero, unchanged installed EXE+PCK, retained legacy backup; release handle and install test ZIP with verification of both byte contents, no leftover transaction backup, no automatic relaunch, and exact exported-script sync.
- PASS: Godot 4.5.1 pc_update_smoke confirmed exported script, PID wait and rollback markers; creator/hair/appearance/layout/camera regressions pass. Existing headless RID cleanup errors in PC updater and PC platform tests remain, despite exit 0.
- BLOCKED: end-to-end updater install into actual game root, because Restart Manager reports System PID4 file lock. No operating-system restart performed. Must verify subsequent real update and release manifests independently.

## v0.3.210 follow-up recovery evidence
- PASS: temporary Windows test of identical but OS-locked EXE plus different PCK, successful unchanged-EXE skip and PCK update; old backup preserved and final SHA256 for both files matches staged ZIP.
- PASS: actual root EXE SHA256 matches official v0.3.209 ZIP; actual root PCK successfully installed; both installed hashes checked against ZIP, recovery exit 0, original update-backup files preserved.
- PENDING: release CI v0.3.210 and standalone Godot update UI from a subsequent published release.


## Ears v0.3.211 — 2026-11-28
v0.3.211: Verified exact six source PBR image hashes, 2048px resolution, 20,358 original triangles, 12 expected L/R meshes, no skeleton or animation changes (scripts/verify_ear_collection_v211.py). Ear smoke validates 6 swaps, head bone5 movement, color balance, offset/scale/spread per-style switching and disk persistence. 15 Godot tests exit0, 12 clean, three known dummy renderer cleanup errors. OpenGL 1673x940 Ears screenshot reviewed (Creator Review/ears_v211_elven.png). Android device and release manifest validation pending.

## v0.3.212 test evidence
- PASS: creator_camera_controls_smoke.gd asserts no bottom Y=841 camera buttons, retained left rotate and zoom, vertical camera height clamps and target motion, Ears panel controls in bounds, live Ear XYZ nudge/reset, mirrored Yaw and Reset Rotation, disk persistence.
- PASS: ear_appearance_smoke.gd all six textured style pairs with original 66-bone head mount, left/right mirror X/Y/Z validation, inner-edge hinge pivot invariant and original zero-rotation geometry, stored per-style XYZ/size/spread/rotation and reload, untouched PBR materials.
- PASS: 1673x940 NVIDIA GTX 1080 Ti/OpenGL Ears panel capture ears_v212_rotation_controls.png and ears_v212_side_camera.png; screenshot inspected, no bottom controls or panel overlap.
- PASS: full 16 Godot 4.5.1 headless regression scripts exit 0 with FOH_TEST_PC=1: creator_workshop, creator_v204_scale, creator_v205_ui, creator_preview, creator_camera_controls, character_appearance, appearance_head_fit, appearance_xyz_ui, appearance_style_switch, hair_color, ear_appearance, inventory_desktop_layout, display_camera_persistence, pc_update, pc_platform, inventory_pause_and_blend. Eleven clean. Five known/null-material or leaked-RID emitter scripts: appearance_style_switch, hair_color, pc_update, pc_platform and inventory_pause_and_blend; success markers and exit0. The original creator_preview smoke was adjusted to explicitly select No Ears to avoid user persistence affecting its hair-only assertion.
- PENDING: physical touch/gamepad and right mouse manual interactive verification; Android signed APK and Windows ZIP export/upload; auto-updater manifests; user-approved visual ear fitting.

## v0.3.212 verified publication — 2026-11-28
Godot Android and Windows workflow 46189993001 completed SUCCESS on source commit e54f612ad5036358f0c73e992c8d53ec6601d627. Production export, Windows package, APK production signing identity, artifact upload and stable release all succeeded. Release v0.3.212 targets that exact commit; APK Android-DnD-Roguelike.apk 557830282 bytes SHA256 c03d19d81153989b14e3a616f0978e7f079f39aa442aa9313355ef2fb31d8c6e; Windows ZIP Forests-of-Hell-Windows-x64.zip 561311813 bytes SHA256 12904b28b6810062813371d7030bed7ccf1f3fe15f434aea46557378489091fc. Verified both live releases/latest/download/update.json and windows-update.json HTTP200, versionCode=233, versionName=0.3.212, versioned v0.3.212 asset URLs and matching APK/Windows SHA256. 16/16 local Godot regressions exit0, 5 previous dummy-renderer cleanup errors with success markers. User-reported Windows updater resolution is outside this release; updater sources unchanged. Physical Android and manual drag/ear seam approval remain unverified.

## v0.3.213 UI tests and source-fidelity evidence
PASS: PSD on Stormfather matches exact uploaded PSD SHA256 1a7d8305d4f6051645d3e05729361a348a4d21ce8381bc58a844dd30f7f5c3b2. 55 layers parsed, 22 source native-size lossless alpha PNGs plus 2 trimmed copies, Godot import compress/mode=0 size_limit=0. PASS: creator_psd_theme_smoke checks source frames, wide preview/right panel clearance, Cinzel Decorative glyph shader, MedievalSharp controls, Body height/frame/weight sliders, gender selection, Hair/Ears preserved. PASS: 1673x940 GTX1080Ti OpenGL screenshots Creator Review/creator_psd_v213_body.png and creator_psd_v213_hair.png visually inspected; temporary neutral skin for capture restored original user settings. PASS: scripts/test_creator_psd_v213.py 17/17 Godot 4.5.1 headless regressions exit0 with FOH_TEST_PC=1; five older renderer error emitters are appearance_style_switch, hair_color, pc_update, pc_platform, inventory_pause_and_blend. Updated expected number of PSD panels and made PC first-person camera test use saved body height scale as actual world camera does. PENDING: mobile device text/touch, true installed Windows play, CI signed APK/ZIP and both updater manifests.

## v0.3.213 verified production publication — 2026-11-28
GitHub Actions Godot Android and Windows run 46200519761 completed SUCCESS against source commit 3c93a1065b265f8c2d324283c72eb3d0e7247972: both Godot exports, Windows packaging, existing production APK signing identity verification, artifact upload, and stable release publication passed. Public release v0.3.213 targets that exact source SHA. APK Android-DnD-Roguelike.apk 559712746 bytes SHA256 6bce547f774d430bea078c54201aef104ad2df1d4b6edef993f69da9c9089d41; Windows ZIP Forests-of-Hell-Windows-x64.zip 563152860 bytes SHA256 6fbf406dcaf9aaa5819ca93d28180d94ae5922fb9ecaed045e576d2bde12b772. Both live /releases/latest/download/update.json and /windows-update.json fetched HTTP 200 with versionCode 234, versionName 0.3.213, matching exact release URLs and asset SHA256. Local 17/17 Godot4.5.1 regression suite success with five preexisting dummy-renderer cleanup errors. Physical Android device interaction, landscape/portrait typography and user approval remain outstanding. Unrelated local edits/updater code deliberately untouched.

## v0.3.214 test gates
PASS exact private appearance backup SHA256 C167EA8E8112F4569DBDE961684738DBF19673A230F54924349A4E6562FC8025 outside repo; all Wavy/Short/Braid user XYZ and size values retained. Legacy ear mapping Human/Aquatic migration version2 and associated fit profiles; no rig change. PASS appearance_v214_ui_smoke: PSD gender icon bounds/click, left panel position, model thumbnails selection and scrolls, hair/beard/ear numeric PSD controls and scroll size, beard scale, both custom skin colors, six disabled placeholder slots. PASS appearance_v214_mapping_smoke: mapping and beard/ear settings, per-style data retained. PASS campfire_v214_smoke: 30 original mesh, 63 animation channels, loop, ground offset ~.065m, warm flicker, collision. PASS campfire_world_v214_smoke tavern (21,0,0), campfire (19,0,11.4) 11.57m separation, entry clear. HD map fidelity: all 10 user 2048x2048 map bytes exactly equal between source and game asset; glTF zero skins, 30 meshes, 1 anim/63 tracks. PASS original 17 Godot regression scripts exit0 in scripts/test_creator_psd_v213.py (FOH_TEST_PC=1); known renderer cleanup warnings in 5 prior smokes. Real NVIDIA OpenGL screenshots Creator Review/v214_body/hair/beard/ears/skin_tone.png inspected; fixed model thumbnail image clipping and spaced rows. PENDING physical device QA and signed release/checksum manifests.

## v0.3.214 verified production release — 2026-11-28 US Eastern
Godot Android and Windows workflow run 46205818922 completed SUCCESS against source 6abcf103794ce658f9bff8c9b7622e59662aa718. Verified both Godot exports, Windows x64 package, existing production Android signing identity, artifact upload and stable release publish; public release v0.3.214 targets exact source commit. APK Android-DnD-Roguelike.apk 610418232 bytes SHA256 cc1823f5937543ae8b575b22b03506ff9114c3b48f61aa7679ecad246d3c510e. Windows ZIP Forests-of-Hell-Windows-x64.zip 613781987 bytes SHA256 19878a689fc0304f0b862c15f8de14466c081f3cbff68bc25943239db14996d3. Verified both public /releases/latest/download/update.json and windows-update.json HTTP200, versionCode=235, versionName=0.3.214, versioned v0.3.214 URLs, and correct respective asset SHA256. User's appearance.cfg restored precisely to private original backup SHA256 C167EA8E8112F4569DBDE961684738DBF19673A230F54924349A4E6562FC8025 after tests; original hair fits preserved, ear mapping will migrate when new game is loaded. 17 original Godot regressions and four new focused smokes passed locally; preexisting headless dummy-renderer warnings remain. Physical Android/installed Windows UI, user ear/beard fitting and in-world campfire visual acceptance not yet done.

## v0.3.215 test evidence. PASS race_v215_smoke: 17 parents/23 exact rows,19 subrace labels,11 marked inherited,60 randomized samples per race/subrace respecting inclusive height and 6 hex colors, correct ears/frame/weight, saved race/profile restoration and original hair/beard fits. PASS body_ranges_v215_smoke min30 max120in,40-300lb,.25-2frame, real model scale and disk save. PASS creature_attack_v215_smoke complete original Goblin2.5s at1.6667x and Twig2.3667s at1.5778x each actual1.5sec, original combat interval/damage unchanged; Beetle lunge0.48. PASS campfire_scale_v215_smoke8 animation samples, corrected3 static flame card scales and preserved original wood with max flame width<=1.17m; original campfire_world_v214_smoke passes. PASS GPU OpenGL screen captures Creator Review/v215_race_drow, race_dwarf_incomplete, min_body, max_body and campfire_world reviewed. PASS full17/17 existing tests; older dummy-renderer cleanup errors still occur. User appearance private backup SHA A828EE319E95305C06617BF2D485A1CE01BEA25A4D23B9DA08C25DFA265EAD02, restore after tests. PENDING CI signed APK/ZIP, updater manifests, real Android/PC gameplay acceptance.

## v0.3.215 verified production release — 2026-11-28 US Eastern
Godot Android and Windows GitHub workflow run 46211772317 completed SUCCESS against exact source commit 7645f9872debbbf79721120780f7f26d3d5caf3a. Both Godot exports, Windows packaging, production Android signing/identity, artifact upload and stable publication passed. Public tag v0.3.215 targets the exact source commit. Release assets: Android-DnD-Roguelike.apk 610448105 bytes sha256 a022d9812c3770231f6467e25653ba6c49b6e5b4233b9593df0ecdd85e0319a0; Forests-of-Hell-Windows-x64.zip 613809770 bytes sha256 02efcb5e2f65b0175ec0116966510f732924280aa1ea818b6b65a3fd173f3bdb. Both LIVE releases/latest/download/update.json and windows-update.json returned HTTP200, versionCode236, versionName0.3.215, v0.3.215 versioned download URLs and respective correct matching artifact SHA256. User original appearance.cfg was verified restored EXACTLY from private backup with SHA256 A828EE319E95305C06617BF2D485A1CE01BEA25A4D23B9DA08C25DFA265EAD02 after tests. Original 17/17 regression suite passed and 7/7 focused race/body/combat/campfire/legacy UI/mapping tests passed; known headless dummy-renderer cleanup warnings remain. Physical Android and installed Windows gameplay/user visual acceptance not verified. Preexisting unrelated local modifications intentionally unstaged.

## v0.3.216 layered attacks local verification

PASS godot/tests/layered_attack_v216_smoke.gd: 66-bone current player, 28-bone provided optional female goblin, 72-bone Goblin Warrior; original source clips and track counts unchanged, all required Hips/Spine descendants present. Real skeletal pose rotations: hips and walking thighs differ by 0.0 rad from baseline walking at the same time while upper arms differ by 0.81–2.39rad, nonzero leg stride, moving/stationary mask switching, attack completion, replay and cancellation.
PASS godot/tests/layered_world_v216_smoke.gd: actual world spawn player moves while strike overlay remains active, original 1sec attack cooldown, Goblin Warrior spawns native original rig and can set walking legs without interrupting its 1.5sec attack overlay.
PASS Godot headless scripts/test_creator_psd_v213.py: 17 of 17 existing smoke/regression tests, 0 failed; old dummy-renderer warnings persist.
PASS additional focused seven test batch: layered_attack_v216_smoke, layered_world_v216_smoke, creature_attack_v215_smoke, race_v215_smoke, body_ranges_v215_smoke, campfire_scale_v215_smoke and campfire_world_v214_smoke, 7/7 passed.
PASS GTX1080Ti/OpenGL GPU v216_player_walking_attack.png captured (active upper mask, continuing player movement), camera framing remains too wide for detailed arm visual acceptance.
PASS current user appearance.cfg backed up privately, SHA256 DB87557B293390C379BC2F8605D1CF215B9B215CA283B25ECF3E58F0D886B9D8 at G:/ChatGPT Projects/Forests of Hell/Appearance Backups/appearance-current-preserved-before-v0.3.216.cfg; DO NOT replace live state from old v215 backup.
PENDING signed Android and Windows CI verification, published APK/ZIP hashes and HTTP200 latest updater manifests. Physical Android touch/animation and installed Windows playtest pending.


## v0.3.216 non-loop locomotion edge case
v0.3.216 final gait fix: original Goblin Warrior Movement_WalkMale_01_Standard and Running clips import with Animation.LOOP_NONE, despite original player walk looping. Filtered Attack Blend2 now uses an independent locomotion AnimationNodeTimeSeek and per-physics source-duration clock to repeat these unmodified original non-loop clips without changing their imported loop metadata, keyframes, skeleton, mappings, textures or original motion. Test godot/tests/layered_loop_v216_smoke.gd passed: after >2 loops thigh rotation continues changing by 0.108rad and matches same gait phase on cycle repeat (0.0rad), original animation loop_mode remains NONE and all original tracks/bones intact. This fix MUST be included in signed v0.3.216 commit/build; first commit 193fe18 is superseded and not accepted as final.
