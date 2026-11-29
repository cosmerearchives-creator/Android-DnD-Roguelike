# Consolidated change log (non-destructive index)

## v0.3.191 — six imported terrain types and tavern hall (2026-11-27)
- Added grass, dirt, leaves, moss, mud and rocky soil on exactly 1.524m ground cells. 530 placed tiles are drawn through six MultiMesh batches near the starting area and tavern approach; the existing continuous collidable grass ground remains underneath and beyond this initial region.
- Kept five imported ground GLBs and the open-roof tavern room byte-for-byte unchanged. Replaced only the impractical 1.9-million-vertex grass-source geometry with a four-vertex ground plane using all original 2048px embedded PBR maps, with source untouched. Imported original full-resolution PBR companions for all six terrain types and the tavern.
- Added a darkened runtime ground shading treatment and perimeter-only feathering, preserving original albedo, metallic/roughness and normal texture maps. Grass source's emissive map is retained but deliberately disabled on ground.
- Integrated the full-detail tavern as an accessible open-roof hall in the forest clearing, facing the player approach, with simple wall/hearth colliders and a 2.1m collision aperture. Existing doorway visual was probed at the 8–9ft height range; an 8ft capsule traversed ten test locations without obstruction. Character rigs and scales remain unchanged.
- Godot 4.5.1 graphical PC scene and screenshot confirmed, nine relevant smoke tests passed, all original embedded/extracted source image bytes verified. Physical Android rendering/frame-rate verification, more sophisticated biome transitions and tavern roof/furnishings remain future steps.

## v0.3.190 — fitted male leather armor with equip visuals (2026-11-27)
- Adapted the recovered female leather armor design to the original user-approved 84-bone male rig; changed only armor geometry/weights. Original male and female assets remain unchanged.
- Exported a fitted standalone male armor GLB and an armored male GLB that retains the exact original male binary buffer, skeleton hierarchy, Running animation and full-resolution embedded textures.
- Male Leather Armor on the Body equipment slot selects the armored model in the inventory portrait and active game world; unequipping reverts the male to his original appearance. Added armored male variant to Humanoid Animation Lab.
- Godot 4.5.1 headless import and targeted armor/inventory/PC smoke tests pass. Hardware visual and release-artifact verification remain separate gates; see `TEST_CHECKLIST.md` and `KNOWN_ISSUES.md`.
## 2026-11-27 — documentation continuity milestone
Nine root documentation files established/updated from repository and existing docs; no gameplay, tracked asset or build configuration changes; no application version increment. Verification and commit SHA recorded in `HANDOFF.md` after push.

## v0.3.188 — latest observed local version
`version.properties`: versionCode 209, versionName 0.3.188; checkout commit `ca48539` message: "Publish final PC fullscreen update as v0.3.188". GitHub binary artifacts not independently checked by this audit.

## v0.3.186–v0.3.187 — PC camera/loading and fullscreen follow-up
`docs/pc-free-mouse-look-startup-v0.3.186.md` documents mouse-driven camera and forest first-entry staging. Recent commits `d0d0bd8` and `e00dcdc` add Windows auto-update, F11 fullscreen and fix F11 from maximized windows.

## v0.3.185 — dual-platform build and PC inputs
See `docs/pc-windows-dual-platform-v0.3.185.md`.

## v0.3.184 — combat foundation
See `docs/combat-foundation-v0.3.184.md`.

## v0.3.174–v0.3.182 — tabs, bestiary, casting, quadruped
See `docs/inventory-tabs-and-spawn.md`, `docs/forest-bestiary-roaming.md`, `docs/lean-cast-v0.3.176.md`, `docs/quadruped-wolf-import-v0.3.182.md`.

## Earlier Android and sprite history
`README.md` records the long version history starting with v0.3.53 and prior builds. Preserve it as historical record; do not rewrite or replace that history with this index.


## v0.3.192 — 2026-11-27
- Replaced grass with 3,028-vertex user source + original PBR; moved original to asset review.
- Added terrain hole underlays, nearby-material edge-only feather shader and in-game 0–30in live saved blend slider.
- Saved fullscreen/window position/size and first-/third-person camera perspective and zoom/FOV.
- Inventory now truly pauses world/AI/clock; resumes on close.
- Added ornate 4-tab equipment/item/material/quest UI with actual player model, actual quest progress, 15 equipment slots and save migration for Secondary, new tests and documentation.

## v0.3.193 — 2026-11-27
- Imported 4 original high-resolution forest-clutter sheets as 48 separated named variants, preserving full-res PBR image bytes and moving originals to Beastiary Review.
- Added 40 active biome-aware instanced clutter types (1,666 decorative placements): grasses, ferns, plants, rocks, leaves, twigs, branches, mushrooms, moss-like growth, roots, pinecones; 8 extra broadleaf variants retained and 4 requested short-grass models remain missing.
- Matched irregular terrain mesh rim elevation and lightly normalized same-type tile edge albedos via world coordinates while retaining per-material blend slider and original tile interiors. Added source/checksum/regression gates and PC visual review.

## v0.3.194 — 2026-11-27 — Inventory visual foundation
- Refreshed functional 4-tab desktop inventory with 10 distinct high-quality custom 9-slice/portrait assets, dark leather panels, crafted bronze trims, responsive selection, clear 15-slot character equipment panel, compact 5e stats, corrected icon grid and selected item descriptions.
- Hide in-game HUD when paused inventory opens; restore on close. Retain player models, save migration and all item/quest gameplay. Added landscape geometry and portrait/HUD regression testing; all local tests passing. Android/Windows release verification separate.

## v0.3.195 — 2026-11-27
- New 512px generated carved bronze panel/slot/button/tab skins, embossed leather and high-resolution stone platform portrait backdrop; keep live game character model and skeleton.
- Connected 11x3 inventory grid, enlarged framed selected-item metadata, decorative upper status strip, clearer layout for four tabs. Correct stale equipment-slot descriptions: Chain Mail -> Body and Longsword -> Main Hand even if a previously selected slot differed. Added screenshot review and regression tests. No gameplay mechanics altered.

## v0.3.196 — 2026-11-27
- Replaced generated Equipment UI imitation with original user's approved bronze/leather artwork, exact pixel crops for menu, stats, inventory grid and details, eight right-sided slots adapted from existing source, retained 15 functional click targets and original 3D character preview. Dynamic inventory selection/equipped item icons, stats and gameplay state unaffected; other three tabs remain on their existing designs. Added source-sha integrity and desktop layout regression gates, real hardware-rendered screenshots and review records.

## v0.3.201 — playable goblin and modular equipment

Adds the female goblin and female human fitting models, equip/unequip leather, face zoom and hair sizing in the desktop creator, revised inventory and menu artwork, and improved ground blending.

## v0.3.202 local release candidate

The user-supplied Female No Race Base is the only playable character. Height, frame width and body depth are saved and available in the creator. Experimental weight and muscle sliders were removed. Existing character selections resolve to the sole playable model. The female base is unarmored and contains its original 66 joints and ten source animation clips. Creator, saved scale, PC controls, inventory and terrain headless checks passed. Physical device and equipment fit verification remain outstanding.

## v0.3.204 creator scale correction candidate
- Replaced contaminated cropped UI composites with clean source-derived nine-slice panels/buttons and slider textures. Original 1900x1900 and 1673x940 source images unchanged. Local Godot4.5.1 tests creator_workshop_smoke and creator_v204_scale_smoke pass. Release and physical screenshot QA pending. See docs/creator-scale-v0.3.204.md.

## v0.3.205 — Creator UI compact styling and pedestal
Actual desktop render validated smaller navigation and arrow borders, stronger active selection, bright slider rails, caption spacing and clean isolated stone stage beneath existing character feet. Original source art, original female 66-joint rig and game mechanics unchanged. Updated stale legacy creator preview regression to dedicated scene. Publication verification separate.

## v0.3.205 publication verification — 2026-11-28
GitHub Actions run 46163037849 completed SUCCESS, including production signing and stable release publication. Release v0.3.205 targets d5a5f4043a08780214c12c885a50cfda55f87ef2. Verified public Android APK (540573185 bytes), Windows x64 ZIP (544121874 bytes), and both live updater manifests at /releases/latest/download/{update.json,windows-update.json}: versionCode 226, versionName 0.3.205, matching release download URLs and SHA-256 digests. Android manifest SHA d5d78ce51abc587981918c7027f62631e94d3a1f3b6341ebd72ce34607d83acf; Windows manifest SHA bd64bd7de555672e09fa9a176f71138e7d184f6c528310ebaec7024ef83039ea. On-device visual/UI operation remains unverified.

## v0.3.206 — Head-fitted modular hair/beard and XYZ placement
- Scalp crown / chin aligned to actual head bone using asset-specific mesh upper bounds; three supplied hair variants and full beard follow the existing 66-joint female rig without modifying it. Hair/Beard panels consolidated and have X/Y/Z centimeter nudges plus Reset; Hair Size now visually matches the gold control family. Positions saved via appearance.cfg and reused by game/inventory. Creator preview lighting softened; original source maps unchanged.
- Ten local Godot 4.5.1 smoke tests passed, four real rendered variant screenshots captured. Physical/device/publication checks reported separately.

## v0.3.206 publication verification — 2026-11-28
GitHub Actions run 46165658216 (Godot Android and Windows) completed SUCCESS. The production signing identity passed the existing release signature verification, and stable release v0.3.206 targets source commit d9033a5ea3dd2429080ff08c500fc28fb2760bbd. Verified public APK Android-DnD-Roguelike.apk size 540581920 bytes SHA256 e95625c6ae8e63dca77dbdda9b7ef53382e2c05ea2d9bcf382b89249a2759969; Windows ZIP Forests-of-Hell-Windows-x64.zip size 544131935 bytes SHA256 44cdfbc5d8343656fc258512de41b1fc0872a275899af368dc41c26e9018f024. Verified public latest/download/update.json and latest/download/windows-update.json: versionCode 227, versionName 0.3.206, exact release download URLs and matching APK/ZIP SHA256 checksums. All 10 local Godot 4.5.1 creator/inventory tests passed. Visual check on physical Android device remains unverified; rigid unrigged hair strands have no independent deformation.

## v0.3.207 — independent hair fitting and stable style switching
- Fixed Wavy offsets/size wrongly carrying into Short/Braid while labels remained stale. Each style now saves and restores its own X/Y/Z and Hair Size; the previous configuration migrates only to the selected hairstyle. Existing head BoneAttachment remains stable through selection; only changed mesh is swapped, avoiding an initial ground-origin flash. Slider saves immediately. Source assets unchanged.
- Godot 4.5.1: 11/11 local creator/inventory/camera tests passed; real OpenGL screenshots checked. Android/Windows published release checks separate.

## v0.3.207 publication verification — 2026-11-28
GitHub Actions Godot Android and Windows workflow run 46169088954 completed SUCCESS, including production signing/identity verification and stable release publication. Release v0.3.207 targets source commit ae74b31d604c80c733c1b014f610fbbdb0e4cdb7. Verified public Android-DnD-Roguelike.apk size 540590301 bytes SHA256 cef2fe3d8a205b551a37dbe9a2d3aac2f3bc16f96135271e72f51784a48063c8 and Windows ZIP Forests-of-Hell-Windows-x64.zip size 544138520 bytes SHA256 a6a9d46144a1c788649a02d3362bdae00872f1bc868f063f7a02ebae48ca6512. Verified both live /releases/latest/download/update.json and /releases/latest/download/windows-update.json return versionCode 228, versionName 0.3.207, matching exact public release URLs and checksums. Local Godot4.5.1 11/11 regression smokes and 1673x940 GPU screenshots passed. Physical Android device/touch and walking hair behavior remain unverified; supplied hair is static and rigidly follows the real head bone. No original skeleton, bone maps, animations, texture quality or source GLBs changed.

## v0.3.208 — 2026-11-28
- Added 12 creator hair color presets, a custom hair color picker, immediate model tint and persistent color in world/inventory, while retaining exact hairstyle size/XYZ settings and original hair textures.

## v0.3.209 — 2026-11-28`n- Replaced overlapping Hair Color swatch grid with compact named presets and a custom color picker, preserving color persistence and per-style fit.`n
## v0.3.210 — Windows updater file-lock repair
- Wait for the game and all OS-level EXE/PCK file handles to release before replacing files. Preserve separate rollback backups, validate installed SHA256, and show accurate timeout/restart instructions. Old legacy backup files are not overwritten.

## v0.3.210 follow-up — changed-only installer
- Skip overwriting byte-identical Windows EXEs, allowing changed PCK updates when Windows System still holds the original EXE image handle. Verified local v0.3.209 recovery and both package checksums.


## Ears v0.3.211 — 2026-11-28
v0.3.211: Added 6 selectable textured ear pairs with profile icons, saved XYZ/scale/spread per style, skin-tone picker and calibrated body/ear tint. Rigidly follows original head bone; originals and full PBR textures untouched. Local regression tested, release pending.

## v0.3.212 — creator preview camera and ear rotation
Removed four obsolete arrow/zoom buttons under character preview. Right mouse drag vertically moves preview camera height (left mouse drag still rotates; wheel still zooms). Added per-style saved mirrored ear Pitch/Yaw/Roll with manual +/- buttons and Reset Rotation. Rotates each ear at its inner attachment-edge pivot so default orientation still matches v0.3.211. Fixed Ear XYZ nudge/reset to apply live. The user-supplied extra ear/head geometry was retained, not generated. Updated tests/docs; no updater changes (user resolved separately). Local smokes 16/16 exit0, five preexisting dummy-renderer cleanup errors; live Android and release artifacts need independent QA.

## v0.3.212 verified publication — 2026-11-28
Godot Android and Windows workflow 46189993001 completed SUCCESS on source commit e54f612ad5036358f0c73e992c8d53ec6601d627. Production export, Windows package, APK production signing identity, artifact upload and stable release all succeeded. Release v0.3.212 targets that exact commit; APK Android-DnD-Roguelike.apk 557830282 bytes SHA256 c03d19d81153989b14e3a616f0978e7f079f39aa442aa9313355ef2fb31d8c6e; Windows ZIP Forests-of-Hell-Windows-x64.zip 561311813 bytes SHA256 12904b28b6810062813371d7030bed7ccf1f3fe15f434aea46557378489091fc. Verified both live releases/latest/download/update.json and windows-update.json HTTP200, versionCode=233, versionName=0.3.212, versioned v0.3.212 asset URLs and matching APK/Windows SHA256. 16/16 local Godot regressions exit0, 5 previous dummy-renderer cleanup errors with success markers. User-reported Windows updater resolution is outside this release; updater sources unchanged. Physical Android and manual drag/ear seam approval remain unverified.

## v0.3.213 — source-PSD character creator and medieval textured lettering
Used the user's layered Body PSD as the real interface artwork, moving right panel outward and enlarging/reframing live character preview. Original title/left/right art, buttons, 3 Body slider tracks/markers, value boxes and gender icons are individually reusable. Replaced plain lettering with dynamic Cinzel Decorative/MedievalSharp antique gold outlined/shadowed engraved grain, via reusable creator_fantasy_theme module. Existing hair/ear positioning, skin tint, character saves and navigation preserved. No global game UI replacement yet and no unsupported new rig. Tests updated for intended panel changes and PC eye-height test now accounts for saved height scale. 17 local tests pass; signed publication and mobile checks separate.

## v0.3.213 verified production publication — 2026-11-28
GitHub Actions Godot Android and Windows run 46200519761 completed SUCCESS against source commit 3c93a1065b265f8c2d324283c72eb3d0e7247972: both Godot exports, Windows packaging, existing production APK signing identity verification, artifact upload, and stable release publication passed. Public release v0.3.213 targets that exact source SHA. APK Android-DnD-Roguelike.apk 559712746 bytes SHA256 6bce547f774d430bea078c54201aef104ad2df1d4b6edef993f69da9c9089d41; Windows ZIP Forests-of-Hell-Windows-x64.zip 563152860 bytes SHA256 6fbf406dcaf9aaa5819ca93d28180d94ae5922fb9ecaed045e576d2bde12b772. Both live /releases/latest/download/update.json and /windows-update.json fetched HTTP 200 with versionCode 234, versionName 0.3.213, matching exact release URLs and asset SHA256. Local 17/17 Godot4.5.1 regression suite success with five preexisting dummy-renderer cleanup errors. Physical Android device interaction, landscape/portrait typography and user approval remain outstanding. Unrelated local edits/updater code deliberately untouched.

## v0.3.214 — creator fitting and tavern campfire
Aligned user PSD male/female icon artwork with actual clickable button frames, moved Appearance left panel down 38px. Made Hair/Beard/Ears preview selection horizontal scroll rows with user-model thumbnail images, vertically scrollable panels, PSD gold rail/diamond HSliders instead of +/- on XYZ/scale and ear Pitch/Yaw/Roll/spacing. Added Beard Scale and independent beard profile persistence. Fixed switched Human/Aquatic meshes/icons and migrate existing per-style fitting profiles to their proper models. Skin Tone now has six disabled race placeholders, two functional independently saved custom color swatches and picker; Makeup untouched. Imported original 29-component animated campfire from user FBX with all original HD 2048px PBR maps, looping playback, subtle warm light and collision by tavern, no gameplay fire mechanics. All 17 prior tests and four new focused tests pass locally; known headless renderer cleanup errors persist. Release pending.

## v0.3.214 verified production release — 2026-11-28 US Eastern
Godot Android and Windows workflow run 46205818922 completed SUCCESS against source 6abcf103794ce658f9bff8c9b7622e59662aa718. Verified both Godot exports, Windows x64 package, existing production Android signing identity, artifact upload and stable release publish; public release v0.3.214 targets exact source commit. APK Android-DnD-Roguelike.apk 610418232 bytes SHA256 cc1823f5937543ae8b575b22b03506ff9114c3b48f61aa7679ecad246d3c510e. Windows ZIP Forests-of-Hell-Windows-x64.zip 613781987 bytes SHA256 19878a689fc0304f0b862c15f8de14466c081f3cbff68bc25943239db14996d3. Verified both public /releases/latest/download/update.json and windows-update.json HTTP200, versionCode=235, versionName=0.3.214, versioned v0.3.214 URLs, and correct respective asset SHA256. User's appearance.cfg restored precisely to private original backup SHA256 C167EA8E8112F4569DBDE961684738DBF19673A230F54924349A4E6562FC8025 after tests; original hair fits preserved, ear mapping will migrate when new game is loaded. 17 original Godot regressions and four new focused smokes passed locally; preexisting headless dummy-renderer warnings remain. Physical Android/installed Windows UI, user ear/beard fitting and in-world campfire visual acceptance not yet done.

## v0.3.215 combined gameplay update. Introduced 17-race left PSD menu, 19 subrace options in scrollable right panel, 11 incomplete ! labels with inherited parent appearance, 23 exact sheet profiles; randomized per-choice height/skin; applied sheet ear/frame/weight, activated 6 race skin swatches plus existing 2 custom slots; saved and restored manual race customization. Expanded height 2ft6-10ft, weight40-300lb, frame.25-2 and real scale caps, auto camera framing. Fixed premature enemy attack animation reset by playing complete original Goblin2.5s and Twig2.367s clips at rate fitting existing1.5s cooldown; Beetle lunge unchanged. Fixed three campfire flame cards with erroneous static scale while retaining original wood source, 29 animation nodes and HD textures. Locally verified 17 existing and new focused tests, creator/campfire GPU screenshots; publication verification separate.

## v0.3.215 verified production release — 2026-11-28 US Eastern
Godot Android and Windows GitHub workflow run 46211772317 completed SUCCESS against exact source commit 7645f9872debbbf79721120780f7f26d3d5caf3a. Both Godot exports, Windows packaging, production Android signing/identity, artifact upload and stable publication passed. Public tag v0.3.215 targets the exact source commit. Release assets: Android-DnD-Roguelike.apk 610448105 bytes sha256 a022d9812c3770231f6467e25653ba6c49b6e5b4233b9593df0ecdd85e0319a0; Forests-of-Hell-Windows-x64.zip 613809770 bytes sha256 02efcb5e2f65b0175ec0116966510f732924280aa1ea818b6b65a3fd173f3bdb. Both LIVE releases/latest/download/update.json and windows-update.json returned HTTP200, versionCode236, versionName0.3.215, v0.3.215 versioned download URLs and respective correct matching artifact SHA256. User original appearance.cfg was verified restored EXACTLY from private backup with SHA256 A828EE319E95305C06617BF2D485A1CE01BEA25A4D23B9DA08C25DFA265EAD02 after tests. Original 17/17 regression suite passed and 7/7 focused race/body/combat/campfire/legacy UI/mapping tests passed; known headless dummy-renderer cleanup warnings remain. Physical Android and installed Windows gameplay/user visual acceptance not verified. Preexisting unrelated local modifications intentionally unstaged.

## v0.3.216 — moving attack animation blending

- Player now keeps walking/running/sneaking leg animation active while executing the original upper-body melee strike; original movement controls, cooldown and damage rolls unaffected.
- Goblin Warrior now retains walking/running legs while its complete original Axe_Spin_Attack plays on upper bones, still fitting the previous 1.5-second attack cadence.
- Stationary attacks use the original full-body clip; a filtered runtime Blend2 with TimeSeek/TimeScale and short fade avoids animation interruptions and resets for successive attacks.
- All supplied 66/28/72-bone skeletons, full bone maps, source animation tracks, native meshes, full-quality texture/materials preserved; Twig Blight and Fire Beetle gameplay unchanged.
- Local legacy regression 17/17 and seven additional cross-feature checks pass; independent pose differences and actual player movement tested; GPU screenshot captured. Physical-device acceptance pending.


## v0.3.216 non-loop locomotion edge case
v0.3.216 final gait fix: original Goblin Warrior Movement_WalkMale_01_Standard and Running clips import with Animation.LOOP_NONE, despite original player walk looping. Filtered Attack Blend2 now uses an independent locomotion AnimationNodeTimeSeek and per-physics source-duration clock to repeat these unmodified original non-loop clips without changing their imported loop metadata, keyframes, skeleton, mappings, textures or original motion. Test godot/tests/layered_loop_v216_smoke.gd passed: after >2 loops thigh rotation continues changing by 0.108rad and matches same gait phase on cycle repeat (0.0rad), original animation loop_mode remains NONE and all original tracks/bones intact. This fix MUST be included in signed v0.3.216 commit/build; first commit 193fe18 is superseded and not accepted as final.

## v0.3.216 VERIFIED PRODUCTION RELEASE — 2026-11-28 US Eastern
The final corrected source commit f97d9cd38a36a5985bb7d5d9716d2a5cd0ab1aff published as v0.3.216 on both Android and Windows using Godot Android and Windows workflow run 46216565503, concluded SUCCESS including complete Godot import/export, Windows ZIP packaging, production Android signing identity verification, artifact upload and stable release publication. Earlier incomplete run 46216099805 from commit 193fe18 was cancelled before artifact upload/publishing and is NOT the released source. Verified release https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.216 targets f97d9cd. APK Android-DnD-Roguelike.apk 610469472 bytes sha256 15b07cfd1a82635a305ce8a2c5b6be29e1206dabb902e1c98ca1e0f4830c7d71. Windows ZIP Forests-of-Hell-Windows-x64.zip 613828983 bytes sha256 0102e5ca9ec964311ef73bf24649b6a70c4ad2335e6edc72394e048e1d9337de. Both actual /releases/latest/download/update.json and windows-update.json returned HTTP200, versionCode237, versionName0.3.216, versioned v0.3.216 downloadable URLs and exact matching respective artifact SHA256. 17/17 existing regression tests and 7/7 previous focused tests passed; four repeated final layer source/loop/world/combat tests also all passed on corrected source. User live appearance.cfg has newer customizations than old backup and was intentionally preserved; separate original/current private copy at G:/ChatGPT Projects/Forests of Hell/Appearance Backups/appearance-current-preserved-before-v0.3.216.cfg SHA256 DB87557B293390C379BC2F8605D1CF215B9B215CA283B25ECF3E58F0D886B9D8 confirmed exact at backup. No changes to skeletons/bone maps/animations/textures. Real installed Android and Windows user playtest remains unverified.


## v0.3.217 - candidate local

## v0.3.217 (2026-11-28 US Eastern) - Imported weapon library, music, hostile raiders
Status: locally implemented and tested; production publishing and physical-device review NOT YET VERIFIED.
User-provided G:/ChatGPT Projects/Forests of Hell/Weapon Import contains 72 named weapons in 37 sheet-aligned categories; source hash review found 70 unique GLBs, two pairs byte-identical. Exact original 70 distinct GLB bytes (1,162,193,988 bytes total), 19-clip animation package GLB (15,943,616 bytes) and supplied Menu Song.mp3/adventure song 1.mp3 copied without compression/downscale/source alteration. Every provided complete 66-bone animation joint map was checked against original female_no_race_base.glb: same full bone count, names, hierarchy and original joint rest transforms; no substitute or new skeleton, maps, poses or clips. Original model PBR material channels remain embedded in GLBs; Godot local extraction produced 179 source maps and 3 from animation pack, 179/179 weapon map import settings compress/mode=0 (lossless) and process/size_limit=0 (no downscale). Whip source explicitly contains scalar PBR material and no texture map; do not invent one.
weapon_manifest.json preserves all 72 named variants and full item-to-source SHA, source family and variant mapping. weapon_catalog.gd lazily attaches existing source mesh to original mixamorig_RightHand BoneAttachment3D without altering GLB bytes; family-based original authored clips are imported in complete 19-clip Weapon namespace following 66-bone gate. Currently inventory Main Hand selection changes the visible equipped weapon and strike clip; new selection UI for individual variants and true ranged-projectile mechanics are not implemented. The 2014 5e rule defaults and existing in-game attack timings/damage movement preserved. The existing catalog requires no new race skeleton.
world enemy auto-spawn replaces Goblin Warrior with Hostile Adventurer on exact original 66-bone user player model; random actual race+subrace profile, skin color, size, ears, hair and beard, source scimitar variant, original walking+upper-body sword slash, 2014 5e Bandit stats (AC12,HP11,scimitar +3,1d6+1), pre-existing 1.5-second test combat cadence. Fire Beetle and Twig Blight preserved. In-world Goblin Warrior spawn disabled (historical bestiary and test code retained to avoid regression). Quest display updated to Forest Raiders, historical save progression key intentionally preserved for compatibility.
ForestLoading persistent music AudioStreamPlayer switches original songs menu -> world -> menu, loops each, volume -26 dB (low). No permanent user volume preference added.
Source 66-bone animation rig test, actual live equipment swap and authored attack, eight generated raiders across five races, original music transitions, no-Goblin spawn and 12 focused legacy+new smokes PASSED. scripts/test_creator_psd_v213.py 17/17 existing regressions PASSED. scripts/verify_weapons_v217.py passed exact SHA/material/clip/source count gate. Local Godot 4.5.1 import complete EXIT0. Existing Godot dummy-renderer/ObjectDB exit warnings remain. The private appearance.cfg restored after regressions, verified same SHA256 D7B460BC15D2DA349474C3CB916E0852C89D8001555853F17F499868BBF9AE51 as original pre-test backup G:/ChatGPT Projects/Forests of Hell/Appearance Backups/appearance-before-v0.3.217-testing.cfg.
USER ASK: Future repeatable fur texture on colored skin is feasible with tiled detail albedo/normal and a masked skin-only shader. No user-supplied fur patch exists in Weapon Import or Songs; DO NOT generate substitute texture, do not claim this feature implemented. Await actual high-resolution fur patch from user, then implement full-resolution repeat on supplied skin UVs/material layers.
Known unverified items: Real Android installed playtest, Windows visual quality, weapon orientation/alignment for each category, texture channels on production export, animation-to-hit timing with projectile weapons (not built), huge 1.16GB source library APK size/budget, automatic release/download manifest validation. Preserve preexisting unrelated modified godot/project.godot and front_menu.tscn and other untracked files. DO NOT stage them.


## v0.3.218 ? supplied fur and compact content delivery (2026-11-28)
v0.3.218 CANDIDATE (not yet verified published): Added 2048px supplied bugbear fur detail to Skin Tone, with enable checkbox, independently saved fur color and repeat density; preserved existing body skin and PBR maps. Added first-install resumable GitHub PCK downloader, six asset groups per platform, checksum-addressed cache, export pipeline for compact installers with original character/music/game functionality. Smoke tests passing locally; signing/public release and device QA pending.


v0.3.218 local gate follow-up: 17/17 existing regressions, 6/6 weapon/music/raider/layered combat checks and 3/3 new fur+installer checks passed. GTX1080Ti GPU fur comparison after clean-source-island mirrored tiling shows black UV gaps corrected and underwear visible; source image/UV atlas unchanged. Public signed compact installer, downloaded PCKs and device QA remain unverified until GitHub workflow succeeds.


## v0.3.219 ? Fur normal and inventory visuals (2026-11-29)
v0.3.219 CANDIDATE: new independent fur normal-map depth slider using unmodified supplied 2048px RGB map; restyled inventory using existing ornate PSD gold/dark assets with model-backed source weapon thumbnails and broken-image indicator for owned items lacking matching 3D assets. Empty slots no longer display placeholder item art. Source commit/release verification pending.


## v0.3.219 local QA evidence
v0.3.219 verification follow-up: local Godot 4.5.1/GPU gates PASSED: 17/17 legacy creator-PC suite, 8/8 targeted mobile and desktop inventory / fur tests, and 6/6 weapon/music/raider/layered attack tests. NVIDIA GTX1080Ti OpenGL3 screenshots reviewed at G:/ChatGPT Projects/Forests of Hell/Creator Review/inventory_v219_gpu.png and fur_v218_comparison.png (v219 normal map active). Model-sourced Longsword thumbnail and broken-image Ration indicator confirmed on GPU, original character PBR preserved. Original user appearance settings restored exact SHA C557326BA96040CC1F62525409996DF48EA1ECD6916568F084600B5671173ADF. Preexisting Godot renderer cleanup warnings persist; real device testing is pending. GitHub production release remains unverified until CI succeeds.


## v0.3.219 verification / production gate
v0.3.219 VERIFIED PRODUCTION RELEASE 2026-11-29: final commit 7ac125bc955d3f48aefaf52aa63330fbb805b6ec published at https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.219 by Godot Android and Windows workflow run 46229001369, final conclusion success, including checkout, full Godot import/regression suite, 6 Android plus 6 Windows PCK export, compact installer exports, Windows packaging, production Android signing certificate verification, artifact upload and stable release. Release targets exact source SHA and has 19 files. Signed Android APK Android-DnD-Roguelike.apk 51,194,189 bytes SHA256 e3659d60ee6f4e5015dd8d5850a65b94a2db2afc29cc78c14a874fc6e483076b; Windows ZIP Forests-of-Hell-Windows-x64.zip 58,869,218 bytes SHA256 c68ca687563a3a990b182ce7a053bcfde79a4c25b75e863eedbca8688d78721f. Both public update.json and windows-update.json fetched and validated versionName0.3.219, identical release digest; both content platform manifests fetched, all 6 packs each matched actual published size and GitHub SHA256. In-game automatic updater and first-launch pack download on an actual Android phone/Windows installation remain unverified. 17/17 prior creator/PC regressions, 8/8 fur/inventory focused, 6/6 weapon/music/raider/layered combat tests passed before commit; local NVIDIA GTX1080Ti GPU inventory/normal rendering passed. User appearance.cfg unchanged, exact SHA C557326BA96040CC1F62525409996DF48EA1ECD6916568F084600B5671173ADF. Known limitations: 3D thumbnail preview budget 10 simultaneous models and actual phone GPU performance/visual quality needs playtest.


## v0.3.220 — Fur shells, fitting room and inventory styling (2026-11-29)
v0.3.220 CANDIDATE: true 3D undercoat+guard shell fur with independent Skin Tone length/density, original full-quality masks; dedicated developer Equipment Fitting Room XYZ/PitchYawRoll/Scale per variant/hand, animation preview/frame control and per clip speed/save/export wired to player and hostile NPC; no bright orange inventory selection glow. Source and GPU smoke tested; public signing/release pending.


## v0.3.220 animation-rate preview regression gate
v0.3.220 prepublication fix: corrected fitting-room preview animation speed to use the AnimationPlayer speed_scale exactly once (play custom_speed=1). A new smoke assertion verifies selecting 1.50x produces get_playing_speed()=1.50, not 2.25. Existing actual player/NPC rate multiplier and combat cooldown were already correct. Change is bundled in the same source version 0.3.220/code241 and original prepublication build is automatically cancelled by concurrency.cancel-in-progress.


## v0.3.220 — Verified final release and outstanding device QA
v0.3.220 PRODUCTION VERIFIED 2026-11-29. GitHub Actions Godot Android and Windows run 46274293312 completed success from exact source commit aa04f586623f187fca1b7391dbf12cf79a143e3e; release https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.220 published 2026-11-29T14:58:03Z. All import/rig/fur/fitting/inventory regressions, downloadable content pack export/mount, compact Android/Windows export, Android production signing identity, artifact upload, and release publication passed. Public assets 19 including 12 PCKs and update.json, windows-update.json, content-android.json, content-windows.json. Each platform's six content PCK sizes and SHA256 digests matched its downloaded public content manifest. Both update manifests matched installed release APK/ZIP digests and versionName=0.3.220. Signed Android APK size 51,241,390 B SHA256 1b25bcf442bfaa8911ca7b6db7246082bae273a436610d37f3379d207973de7a; Windows ZIP size 58,909,305 B SHA256 a2a27e9420f8d88b755035037582e6ab3a822774507d85a983269fd360c29dde. Godot v0.3.220/code241. Source 1254x1254 original masks remain byte-for-byte and the original 66-bone Skin/Skeleton and all bone maps untouched. In-game first launch download, actual Android device FPS, fur body-region mask, touch controls, and secondary-hand IK are NOT device verified. User must manually fit each weapon; bundled defaults remain {}, with local profile export for future approved release. Legacy v0.3.219 preserved as rollback.
v0.3.220 RELEASED VERIFIED: 5+3 skinned 3D shell fur, adjustable undercoat and guard mask length/density, full original source assets; 37-category equipment fitting room with local per-variant/hand/clip transforms and speeds including preview-speed correction; muted bronze inventory selection; signed compact Android and Windows releases plus 12 verified downloadable PCKs.


## v0.3.221 — immutable cached assets, shell fur, square inventory, stable weapon fit (2026-11-29)
v0.3.221 source candidate: immutable v0.3.220 pack URL/SHA reuse all six Android+six Windows PCKs; stable source/import/Godot fingerprint and selective future change builds; no player cache wipe or texture/compression change. Undercoat 5 compact shells default .005/max .015 model units, outer alpha-tip fade, guard and original full-quality masks untouched. 15 ornate dark-bronze square 76x76 equipment slots, square item grid, original value_box.png reused. Weapon-fit XYZ/Pitch/Yaw/Roll/Scale moved from engine-managed BoneAttachment3D to child WeaponFitOffset with quaternion visual-anchor compensation, pauses animation during fitting; source 66 bones and all GLBs/animations untouched. 12/12 local Godot regressions, GPU extreme fur/UI/55-degree axe screenshots and full original asset SHA/rig checks passed. Source release v0.3.221/code242, signed/public publication still pending; real Android cache/FPS and two-handed IK unresolved. Details docs/content-cache-fur-inventory-fitting-v0.3.221.md. Original appearance.cfg and hero.cfg restored byte-identically; old unrelated worktree edits/untracked files untouched.


## v0.3.221 portrait inventory geometry
Also made every original mobile/portrait equipment button a genuine square (side = max(64, min(82, row spacing − 1))), without changing approved model, tabs or touch actions; a separate no-PC-override regression test and CI gate validate all 15 and minimum 44px.
