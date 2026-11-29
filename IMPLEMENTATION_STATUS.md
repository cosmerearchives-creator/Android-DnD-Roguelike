# Implementation status — evidence-qualified audit
Audited 2026-11-27 against checkout `ca48539a876ccf6f9355bbc11f1d89788abd1202` (`main`, `version.properties` reports 0.3.188 / code 209). This was a **static repository/documentation inspection**, not a fresh build, runtime session, GitHub release retrieval, or hardware playthrough.

| Area | Evidence seen | Status and limitations |
|---|---|---|
| Godot entry + scenes | `godot/project.godot`: `front_menu.tscn`, Compatibility renderer; `world.tscn`, `bestiary.tscn`, `inventory_screen.tscn` | Present in repository; full runtime unverified |
| Android + Windows packaging | `.github/workflows/godot-android.yml`, `version.properties`, `godot/export_presets.cfg`; [docs/pc-windows-dual-platform-v0.3.185.md](docs/pc-windows-dual-platform-v0.3.185.md) | Build/release automation exists; downloadable artifacts and signing identity not independently verified here |
| PC fullscreen, updates, mouse and forest loading | `godot/pc_fullscreen.gd`, `pc_release_updates.gd`, `forest_loading.gd`, [docs/pc-free-mouse-look-startup-v0.3.186.md](docs/pc-free-mouse-look-startup-v0.3.186.md), `godot/tests/pc_platform_smoke.gd`, `pc_update_smoke.gd` | Implemented in source; end-to-end user PC check pending |
| Inventory and quests | `inventory_data.gd`, `inventory_screen.gd`, `item_catalog.json`; [docs/inventory-tabs-and-spawn.md](docs/inventory-tabs-and-spawn.md), `inventory_tabs_smoke.gd` | UI/data and progress documented; some item actions/materials/equip effects deferred; device verification pending |
| Combat and enemies | `creature_combat_stats.gd`, `enemy_spawner.gd`, `goblin_variants.gd`; [combat foundation](docs/combat-foundation-v0.3.184.md) | Basic attacks/AC/HP/lock/chase documented; temporary real-time timing and provisional player stats; incomplete 5e traits |
| Bestiary and model assets | `bestiary.gd`, seven tracked `godot/assets/*.glb` (see [ASSET_MANIFEST.md](ASSET_MANIFEST.md)) | Model files present; full source rig provenance, complete bone-map verification and texture fidelity unverified |
| Races, clock, sunlight and weather | [docs/racial-backlog.md](docs/racial-backlog.md), [docs/world-development.md](docs/world-development.md) | Historical implementation claims predate/currently cross migration; **not verified in present Godot scenes** |
| Shared animation and rig validation | `humanoid_shared_animations.gd`, `quadruped_shared_animations.gd`, `scripts/validate_humanoid_import.py`, `scripts/validate_quadruped_import.py` | Tools exist; the new user-provided skeleton-only policy needs an audit before further asset work |
| Smoke test scripts | `godot/tests/enemy_spawn_smoke.gd`, `inventory_smoke.gd`, `inventory_tabs_smoke.gd`, `lean_cast_smoke.gd`, `pc_platform_smoke.gd`, `pc_update_smoke.gd` | Present; **not executed in this documentation-only audit** |

## Historical vs current
`README.md` begins with v0.3.53 and describes old illustrated sprite rigs; `docs/world-development.md` describes legacy Android `OutdoorActivity`, while current Godot starts from `front_menu.tscn`. Treat those as historical evidence, not proof of 2026 Godot functionality. Specific design details remain preserved in place.

## Pending verification
End-to-end Android and Windows build, model/skeleton/bone-map completeness, original texture vs imported output, device frame times, latest GitHub release artifacts, multiplayer/quests/items as applicable, save compatibility, F11 and updater smoke. See `TEST_CHECKLIST.md`, `KNOWN_ISSUES.md`.

## v0.3.190 update — fitted male leather armor
**Implemented and locally tested, release not independently confirmed by these checks:** standalone fitted male armor and combined male/armor GLB, equipped Leather Armor visual switching in Godot's male inventory portrait and current world player, restoration on unequip, and animation-lab target. Existing male rig untouched; 84/84 bone names and hierarchy match source, 65 animated shared bone mappings and 40 clips reported. Original male textures compare byte-for-byte to imported companion files. Godot 4.5.1 headless GLB import and `male_leather_armor_smoke.gd`, `inventory_smoke.gd`, `inventory_tabs_smoke.gd`, and `pc_platform_smoke.gd` passed. Hardware visual, GPU cost, PC ZIP, signed APK and updater confirmation remain outstanding until explicitly checked.


## v0.3.191 — ground asset layer and tavern
Implemented locally: six authentic imported material families, one 5ft/1.524m ground grid, six MultiMesh draw batches covering 530 visible cells near spawn/tavern, runtime perimeter feathering (internal edges not yet biome-blended), retained base walkable terrain and procedural scenery, and a full-resolution open-roof tavern room with aligned floor, wall/hearth collision and accessible doorway. Existing character rigs/models unchanged.
Verified: original five ground + tavern GLB SHA256 and 23 source image bytes; full PBR channel retention; graphical Windows OpenGL compatibility launch and live 1280×720 screenshot `G:\ChatGPT Projects\Forests of Hell\Tavern Review\godot-tavern-and-ground.png`; 9 smoke tests PASS including 8ft capsule passage. No Android device render/frame-time test. No publication claim until CI + signed APK and Windows ZIP verification.


## v0.3.192 combined publishing milestone (2026-11-27)
- Implemented new user-provided grass source and reviewed original, terrain underlay and edge-only shader with saved 0-30in live slider, display/camera preferences, 15-slot inventory, ornate SVG four-tab desktop UI, and real inventory pause.
- Local Godot 4.5.1 headless tests and Windows OpenGL previews passed; CI signed Android/Windows publishing and device-side FPS remain subject to release verification. Details and known limits: docs/inventory-terrain-settings-v0.3.192.md.

## v0.3.193 — Ground cover + tile rim refinement (2026-11-27)
- Implemented and locally tested: four GLB collection extracts (48 named models), 40 active variants / 1,666 deterministic instanced plants/debris across 530 local terrain cells, 2048x2048 embedded source textures SHA-identical, Godot 4.5.1 gameplay render and headless smoke, vertex shader rim flattening plus limited shared world-space seam color. Original four source GLBs moved Imports -> Beastiary Review.
- Missing exactly 4/4 requested short-grass assets; 12 broadleaf extras are alternatives, not relabeled grass (4 active, 8 reserved). Some pale moss/white foliage artifacts remain. Square grid seams reduced only partially, and real Android performance not verified. Details: docs/ground-cover-and-seams-v0.3.193.md. Signed APK/PC release verification pending.

## v0.3.194 desktop inventory UI focus (2026-11-27)
- Implemented local: complete custom-art desktop landscape presentation refresh, purpose-built nine-slice frames/slots/tabs/buttons, new actual 3D character portrait backdrop, readable four-column stats, bounded item icons and collection list, actual HUD fully hidden while inventory modal paused and restored on close, compact non-invented item descriptions. Original 15 slots and four tabs, portrait UI, data, save, player rigs unchanged.
- Tested: 13 headless Godot 4.5.1 smokes incl new desktop-layout gate + portrait tabs and pause/HUD test; actual Nvidia GTX1080Ti graphical screenshot of each tab saved to Inventory Review. Not a pixel-perfect recreation of reference; Android visual and production release pending verification. Details docs/inventory-ui-visual-v0.3.194.md.

## v0.3.195 inventory UI presentation (2026-11-27)
- Locally implemented/tested: crafted high-res bronze scrollwork and leather texture panels, separate rectangular active/normal button, tab and slot assets, 650x1060 textured stone model-stage backdrop, stronger item preview hierarchy and visual grid consistency. Real player/asset GLBs and skeletons untouched. 15 equipment slots and all 4 functional tabs remain.
- Fixed item info stale selected slot (Chain Mail correctly Body, Longsword Main Hand), tested in inventory_desktop_layout_smoke.gd. Other 12 smoke tests passed, screenshots captured. Android/PC release and real-device render need separate verification; full parity to image target is not achieved. docs/inventory-ui-visual-v0.3.195.md.

## v0.3.196 user reference Equipment tab (2026-11-27)
- Equipment now renders the user's actual source art panel/title/tab/grids/stone stage with real native Control overlays, actual selected item and equipped items, live player GLB, and 15 interactive slots. Original source PNG exactly SHA-preserved; fitted derivative creates eighth right-side Accessory placeholder using user's own frame and blank leather; image crops unchanged. Other tabs remain functional and retain v0.3.195 styling. Tests: all 13 local 4.5.1 regressions pass, original art integrity + import quality pass, OpenGL visual review screenshot saved. CI signed APK/PC and Android device QA not yet independently verified.

## v0.3.201 — playable goblin and modular equipment

Integrated the supplied 28-joint female goblin, modular leather on supported players, persisted hair sizing, desktop face zoom and updated inventory, menu and terrain presentation. The user accepted the goblin outfit correction after motion review.

## v0.3.202 local release candidate

The user-supplied Female No Race Base is the only playable character. Height, frame width and body depth are saved and available in the creator. Experimental weight and muscle sliders were removed. Existing character selections resolve to the sole playable model. The female base is unarmored and contains its original 66 joints and ten source animation clips. Creator, saved scale, PC controls, inventory and terrain headless checks passed. Physical device and equipment fit verification remain outstanding.

## v0.3.204 creator scale correction candidate
- Replaced contaminated cropped UI composites with clean source-derived nine-slice panels/buttons and slider textures. Original 1900x1900 and 1673x940 source images unchanged. Local Godot4.5.1 tests creator_workshop_smoke and creator_v204_scale_smoke pass. Release and physical screenshot QA pending. See docs/creator-scale-v0.3.204.md.

## v0.3.205 creator visual refinement — locally validated
Implemented unique compact selection/arrow frame families, selected orange highlight, independent visible slider rails, aligned labels/diamond controls and isolated stone stage. Real OpenGL screenshot and five creator/appearance tests passed. Production binary and physical Android review remain independent gates. No gameplay or rig changes.

## v0.3.205 publication verification — 2026-11-28
GitHub Actions run 46163037849 completed SUCCESS, including production signing and stable release publication. Release v0.3.205 targets d5a5f4043a08780214c12c885a50cfda55f87ef2. Verified public Android APK (540573185 bytes), Windows x64 ZIP (544121874 bytes), and both live updater manifests at /releases/latest/download/{update.json,windows-update.json}: versionCode 226, versionName 0.3.205, matching release download URLs and SHA-256 digests. Android manifest SHA d5d78ce51abc587981918c7027f62631e94d3a1f3b6341ebd72ce34607d83acf; Windows manifest SHA bd64bd7de555672e09fa9a176f71138e7d184f6c528310ebaec7024ef83039ea. On-device visual/UI operation remains unverified.

## v0.3.206 creator appearance — implemented and tested locally, release pending
- User-source female character: all 66 original joint names and parents validated, head bone index 5, face +Z. Static hair/beard GLBs fitted by measured mesh bounds without touching textures or bones. Real-time XYZ adjustment/reset/persistence applies via shared APPEARANCE.apply in creator/world/inventory. Dedicated Hair/Beard panel, gold slider and gentler preview light.
- Godot 4.5.1 full 10-test local suite passed, including source bone-follow rotation and saved offsets, inventory desktop (FOH_TEST_PC=1) and inventory pause. Four actual renderer screenshots exist under Creator Review. See docs/appearance-head-fit-v0.3.206.md. Publication/device behavior not yet verified.

## v0.3.206 publication verification — 2026-11-28
GitHub Actions run 46165658216 (Godot Android and Windows) completed SUCCESS. The production signing identity passed the existing release signature verification, and stable release v0.3.206 targets source commit d9033a5ea3dd2429080ff08c500fc28fb2760bbd. Verified public APK Android-DnD-Roguelike.apk size 540581920 bytes SHA256 e95625c6ae8e63dca77dbdda9b7ef53382e2c05ea2d9bcf382b89249a2759969; Windows ZIP Forests-of-Hell-Windows-x64.zip size 544131935 bytes SHA256 44cdfbc5d8343656fc258512de41b1fc0872a275899af368dc41c26e9018f024. Verified public latest/download/update.json and latest/download/windows-update.json: versionCode 227, versionName 0.3.206, exact release download URLs and matching APK/ZIP SHA256 checksums. All 10 local Godot 4.5.1 creator/inventory tests passed. Visual check on physical Android device remains unverified; rigid unrigged hair strands have no independent deformation.

## v0.3.207 — implemented / tested locally, signed release pending
- Root cause: shared hair_offset/hair_scale applied Wavy's adjustment to Short and Braid and left old values on the UI; apply recreated the entire BoneAttachment on each selection. New independent four-profile hair_offsets/hair_scales save/load; legacy singleton migrates only to last-selected style. Style button and slider save correct active values. Keep existing head mount and replace only changed Hair child.
- Smoke: 11/11 passed including immediate-frame Wavy->Short->Braid->Wavy with per-style size/XYZ labels, same head mount, saved values restored; actual OpenGL 1673x940 screenshots inspected. Source geometry, skeleton, all bone maps/textures unmodified.

## v0.3.207 publication verification — 2026-11-28
GitHub Actions Godot Android and Windows workflow run 46169088954 completed SUCCESS, including production signing/identity verification and stable release publication. Release v0.3.207 targets source commit ae74b31d604c80c733c1b014f610fbbdb0e4cdb7. Verified public Android-DnD-Roguelike.apk size 540590301 bytes SHA256 cef2fe3d8a205b551a37dbe9a2d3aac2f3bc16f96135271e72f51784a48063c8 and Windows ZIP Forests-of-Hell-Windows-x64.zip size 544138520 bytes SHA256 a6a9d46144a1c788649a02d3362bdae00872f1bc868f063f7a02ebae48ca6512. Verified both live /releases/latest/download/update.json and /releases/latest/download/windows-update.json return versionCode 228, versionName 0.3.207, matching exact public release URLs and checksums. Local Godot4.5.1 11/11 regression smokes and 1673x940 GPU screenshots passed. Physical Android device/touch and walking hair behavior remain unverified; supplied hair is static and rigidly follows the real head bone. No original skeleton, bone maps, animations, texture quality or source GLBs changed.

## v0.3.208 hair color — local implementation
Godot creator adds a hair palette and custom color picker, shared persistent Color in appearance.cfg, and original-material-preserving per-mesh overrides reused by creator/world/inventory. Dedicated hair_color_smoke passes, and existing creator/hair/fit smoke tests pass. Inventory pause test success marker appeared with dummy renderer cleanup errors; device QA outstanding. Publication not yet verified.

## v0.3.209 hair UI — local tests`nNew compact Hair Color dropdown plus custom picker fit the designed controls area without the former overlap. Preset data is independent from future race-selection policy; no race restrictions imposed. Godot 4.5.1: 11/12 clean regressions, inventory pause completion with known renderer errors; production CI and device acceptance outstanding.`n
## v0.3.210 Windows updater — implemented and locally regression-tested, publication pending
User screenshot and on-disk log confirmed Windows EXE sharing violation. Added exclusive-handle wait, timeout guidance, isolated rollback backups and installed checksum verification to existing external PowerShell updater. The real root EXE remains locked by Windows System PID 4; no local overwrite completed. Temporary executable/PCK integration tests (locked and unlocked paths, previous backup preserved) pass. Godot updater/loading smoke passed with pre-existing headless RID cleanup warnings; full Windows installed-game update, restart, Android signing and CI release remain separate verification gates.

## v0.3.210 real recovery completed — local install
On Stormfather, recovered the v0.3.209 Windows installation without killing System PID4: executable was already identical to the published package, so updater left its locked bytes intact; PCK updated successfully and both installed hashes match downloaded verified release ZIP. Old backup files retained. Source extension in progress for future releases; CI and full application launch/device test separate gates.


## Ears v0.3.211 — 2026-11-28
v0.3.211 local test: All six named textured ear pairs (plus None) in Ears panel with side thumbnails, per-style XYZ, scale, spacing saved/reloaded, skin tone picker shared with body, rigid head-bone follow. Source full fidelity verified, no new skeleton. 15 local tests exit 0 (12 clean), production publication pending.

## v0.3.212 local tested, release verification pending
- Removed all four bottom preview camera arrow/zoom controls; preserve left-drag/touch rotate and wheel zoom; right-drag vertically pans camera height, clamped.
- Added per-ear-style persisted pitch/yaw/roll, mirrored side rotations with pivot at each inner attachment edge. Kept original 2048px texture quality, full source geometry and original 66-bone skeleton. Fixed live ear XYZ/reset buttons.
- 1673x940 GPU Ears panel visuals reviewed, 16 Godot tests exit0; 11 clean, five legacy null-material/RID cleanup error emitters with success markers.
- Updater untouched after user self-resolved it. No mobile physical verification or release verification as of authoring.

## v0.3.212 verified publication — 2026-11-28
Godot Android and Windows workflow 46189993001 completed SUCCESS on source commit e54f612ad5036358f0c73e992c8d53ec6601d627. Production export, Windows package, APK production signing identity, artifact upload and stable release all succeeded. Release v0.3.212 targets that exact commit; APK Android-DnD-Roguelike.apk 557830282 bytes SHA256 c03d19d81153989b14e3a616f0978e7f079f39aa442aa9313355ef2fb31d8c6e; Windows ZIP Forests-of-Hell-Windows-x64.zip 561311813 bytes SHA256 12904b28b6810062813371d7030bed7ccf1f3fe15f434aea46557378489091fc. Verified both live releases/latest/download/update.json and windows-update.json HTTP200, versionCode=233, versionName=0.3.212, versioned v0.3.212 asset URLs and matching APK/Windows SHA256. 16/16 local Godot regressions exit0, 5 previous dummy-renderer cleanup errors with success markers. User-reported Windows updater resolution is outside this release; updater sources unchanged. Physical Android and manual drag/ear seam approval remain unverified.

## v0.3.213 PSD character creator: locally tested, publication separate
Original PSD source retained byte-identical. Added 22 reusable native-resolution art layers and 2 transparent crop variants, two SIL OFL medieval fonts, reusable antique-gold textured live typography shader. Rebuilt creator chrome and near-1:1 Body panel with interactive original-style sliders and gender symbols; moved right panel outward, expanded/centered preview, applied common new style to remaining appearance pages. Hair, Beard, Ears, skin tint and game saves preserved. Male rig remains unavailable and not substituted; earlier placeholder creation pages unchanged except visuals. 17/17 local tests pass, five known headless renderer errors, live device/release checks pending.

## v0.3.213 verified production publication — 2026-11-28
GitHub Actions Godot Android and Windows run 46200519761 completed SUCCESS against source commit 3c93a1065b265f8c2d324283c72eb3d0e7247972: both Godot exports, Windows packaging, existing production APK signing identity verification, artifact upload, and stable release publication passed. Public release v0.3.213 targets that exact source SHA. APK Android-DnD-Roguelike.apk 559712746 bytes SHA256 6bce547f774d430bea078c54201aef104ad2df1d4b6edef993f69da9c9089d41; Windows ZIP Forests-of-Hell-Windows-x64.zip 563152860 bytes SHA256 6fbf406dcaf9aaa5819ca93d28180d94ae5922fb9ecaed045e576d2bde12b772. Both live /releases/latest/download/update.json and /windows-update.json fetched HTTP 200 with versionCode 234, versionName 0.3.213, matching exact release URLs and asset SHA256. Local 17/17 Godot4.5.1 regression suite success with five preexisting dummy-renderer cleanup errors. Physical Android device interaction, landscape/portrait typography and user approval remain outstanding. Unrelated local edits/updater code deliberately untouched.

## v0.3.214 tested locally (release unverified)
Original Appearance PSD frame, left panel down +38px; male/female icon clickable art aligned. Horizontal scrollable user-model previews for Hair, Beard, Ears. Vertical content scrolling with stationary decorative border, themed gold scrollbars. All position and scale controls and ear Pitch/Yaw/Roll/spacing use native PSD gold-rail sliders, numeric values saved independently per style. New Beard Scale 0.5..3; corrected Human/Aquatic actual meshes/icons with one-time ear profile migration. Skin Tone six disabled race preset placeholders plus two editable saved custom colors, no race system invented. Makeup untouched. Imported original user animated campfire (30 meshes, 29 fire cards, 63 glTF animation tracks, no rig) with full HD maps, loop, warm flicker and collision beside tavern. Original hair user fitting data backed up privately; global defaults NOT set. Focused tests and full original 17/17 regressions exit0, five older dummy-renderer warnings. Physical Android and published artifacts not yet verified.
