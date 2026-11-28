# Known issues and verification gaps
Entries below distinguish **unverified** from **reproduced defects**. No fresh game run or hardware testing occurred in this docs-only audit.

| Status | Issue/gap | Next evidence/action |
|---|---|---|
| Mandatory validation gap | User-provided skeleton provenance and completeness of **all** bone maps not verified across tracked GLBs; historical docs describe generated/estimated rigs | Inventory original supplied skeletons/maps, compare SHA/parentage/rest transforms and imported mappings; **stop development** if an appropriate skeleton is unavailable/incompatible |
| Mandatory validation gap | Original textures vs Godot import format, sizes and material maps not verified; local untracked texture companions exist | Compare source/output/channel list, inspect import flags; do not compress/downscale without approval |
| Not verified | Windows updater, F11 from all window states, free mouse camera and forest progress/loading on real PC | Run launcher and update workflow smoke; confirm manifest/version and before/after behavior |
| Not verified | Android signed release, installer, updater/downgrade and performance with mixed enemies | CI release asset/certificate checks and real Android device playthrough |
| Known partial (documented) | D&D 5e engine not complete: traits, initiative/action rules, rest, spellcasting; provisional 1s attacks/player stats | Write rules tests then connect real sheet/item/race data |
| Known partial (documented) | Inventory Use/material catalog, equipment gameplay visuals, quest rewards/markers and full persistence | Audit runtime bindings and verify targeted tests |
| Historical/current mismatch | Old Android `OutdoorActivity` clock, bed, drow/shade/visibility notes may not represent current Godot scene | Audit source and actual Godot gameplay, label each feature honestly |
| Historical review outstanding | Older bestiary notes report algorithmic skin weights, facing/scale and device deformation concerns | Compare against mandatory user-skeleton policy, visually validate in game before any future model changes |
| Not verified | Forest first-entry hitch improvements beyond single benchmark, performance on target Android/PC hardware | Repeat cold/warm startup measurements and FPS capture |
| Workspace hygiene | Local pre-existing untracked model textures, environmental GLBs and Python scripts | Keep out of documentation commit; owner must decide future integration explicitly |

Update status only with evidence; an old bug note or old test pass is not automatically a current reproduced issue.

## Male fitted leather armor — outstanding release/device gates
The male Leather Armor variant passes Blender rest/running previews and Godot headless checks. **Not yet hardware-verified:** PC/Android onscreen body/cloth overlap during full locomotion/combat, first-person near-camera occlusion with added armor surfaces, frame-time/memory increase from the extra skinned mesh, and signed APK/PC release assets. Godot `pc_platform_smoke.gd` passed but produced shutdown RID-leak warnings; classify those as a regression-monitoring warning rather than a demonstrated new armor defect. No materials were downscaled. The old user's original armor/rig files are unchanged.


## v0.3.191 terrain/tavern follow-ups
Imported tiles are assembled into patches, but neighboring material types still have recognizable polygon/square boundaries; the current shader feathers only the exposed OUTER perimeter, not biome-to-biome seamless transition. The original source grass model is too dense (1.9M vertices) for repeated rendering; its full-resolution PBR maps are reused on a simple plane, with emissive intentionally disabled; assess lighting consistency with future natural terrain layers.
Tavern is inherently an open-roof diorama with one complex 415,499-vertex mesh and 4096px texture channels. Six simple collider volumes approximate walls and hearth; test edge alcoves and other playable races. Android device GPU memory, FPS, APK size and actual 8ft character visual test are NOT yet measured (only physical capsule test and PC graphical preview).
Godot 4.5.1 on Stormfather: `--headless --path ... --quit-after` main-scene boot produced renderer dummy RID/preload errors and one crash, while the separate graphical compatibility launch exited successfully, and 9 headless scripted smoke tests passed. Confirm GitHub CI's Godot 4.4.1 standard boot and export independently. Existing headless smoke shutdown RID-leak warnings remain visible.


## v0.3.192 known visual/feature gaps
- Adjacent original terrain mesh sources have dissimilar UV maps and irregular PBR patches; the new real-time 0-30in edge-only crossfade and square earth underlay reduce bright gaps but do not fully remove straight material boundaries, texture-atlas discontinuities, or visual seams. Further topdown texture baking / mesh continuity should be considered.
- Android device FPS and GPU impact of six neighboring sampled textures not benchmarked. Windows GTX1080Ti graphical smoke passes.
- Equipment UI displays actual character and implemented stats only; unimplemented six-ability-score values/proficiencies show absent/unrecorded, and Quest/Mats tabs don't fabricate unavailable game content. World Drop and Use disabled pending real persistent-world item behavior; Compare is preliminary name/weight.
- Custom ornate styling closely follows references structurally but not pixel-for-pixel; mobile UI retains portrait orientation and uses the same ornamental skin. Verify on target Android hardware.

## v0.3.193 unresolved ground-cover and tile matters
- **Missing four short-grass variants:** the provided ground-plants GLBs contain tall grasses, ferns and broadleaf foliage but nothing confidently classifiable as four short-grass clusters. Do not silently substitute other categories. Request appropriate source sheet later.
- Some pale beige moss-like pieces and green/white-edged broadleaf models from generated sources look less natural than the target; original geometry and maps retained faithfully, should replace with better inputs rather than fabricate corrections.
- Ground tiles still show square grid seam edges in Godot screenshot despite world-space edge sampling, rim elevation matching and added scatter. Per-model UV atlas is non-seamless; future continuous mesh + derived topdown/world-space texture blending likely needed. Overlay strips were tested and rejected due worse visual grid.
- Android device memory/FPS and alpha/material artifacts of 40 concurrent MultiMesh types / 1,666 visible placements have not been measured; smaller area-specific streaming or culling may be appropriate later without reducing texture fidelity.

## v0.3.194 inventory art limitations
- The 4-tab UI now has specific textured frames, less repeated ornamentation, opaque background, readable stat columns, functional slots, stable bounded item icons and proper pause/HUD behavior, but is not an exact recreation of the more intricate approved image references. Generated copper/bronze and stone textures are a functional reusable baseline, not all the intended original high-resolution medieval engraved art; compare screenshot under G:/ChatGPT Projects/Forests of Hell/Inventory Review with user reference for followup.
- Only known 5e/item and character values are displayed; unimplemented 5e proficiency/ability fields aren't invented. Materials and quests reflect real collected game data, which is currently sparse. Item Drop/Use remain disabled absent matching gameplay systems. Android mobile portrait and landscape performance remain physically unverified.

## v0.3.195 incomplete target matching
- Despite higher fidelity, screenshots still lack reference's realistic baroque bronze sculpting, connected full-screen interwoven bronze frame, 3D pedestal and distinct 15 slot icons. Art remains a generated approximation, not pixel-level reproduction. The selected-item preview is compatible, and 11x3 inventory grid improved, but spacing and typography warrant future refinement.
- Top-of-screen panel imitates reference HUD decoratively; gameplay HUD remains hidden intentionally, and no fake HP is displayed. Missing actual 5e character ability score/proficiency data not synthesized; Android device UI visual/performance remains unverified.

## v0.3.196 Equipment reference art limitations
- The exact user-provided 1280×1229 sprite sheet has an equipment portrait panel with 14 placeholders, not 15. Extra Accessory uses a neutral blank source-derived bronze inset and is still a fully functional slot; no independently provided unique Accessory pictogram. Source art and equipment elements are raster strips rather than isolated nine-slice parts, so proportions/letter overlay cannot be pixel-perfect at every resolution. Some stat text is compact and actual missing D&D score/proficiency data remains unrecorded; do not fabricate scores from target mockup. Items/Materials/Quests visual art intentionally deferred. Android physical hardware UI/quality/FPS unverified.

## v0.3.204 creator scale correction candidate
- Replaced contaminated cropped UI composites with clean source-derived nine-slice panels/buttons and slider textures. Original 1900x1900 and 1673x940 source images unchanged. Local Godot4.5.1 tests creator_workshop_smoke and creator_v204_scale_smoke pass. Release and physical screenshot QA pending. See docs/creator-scale-v0.3.204.md.

## v0.3.205 creator remaining visual and feature limits
Source-art derived compact UI better matches approved reference but remains a first-pass approximation (not pixel-perfect). The desktop composition is scaled into portrait mobile viewport; verify legibility/device UI. Gender choice does not replace female base, and non-Body/Hair/Beard appearance tabs plus Race/Class/Background navigation are not fully implemented without compatible assets/rules. Weight remains visual depth scaling only. Android and Windows release confirmation pending.

## v0.3.205 publication verification — 2026-11-28
GitHub Actions run 46163037849 completed SUCCESS, including production signing and stable release publication. Release v0.3.205 targets d5a5f4043a08780214c12c885a50cfda55f87ef2. Verified public Android APK (540573185 bytes), Windows x64 ZIP (544121874 bytes), and both live updater manifests at /releases/latest/download/{update.json,windows-update.json}: versionCode 226, versionName 0.3.205, matching release download URLs and SHA-256 digests. Android manifest SHA d5d78ce51abc587981918c7027f62631e94d3a1f3b6341ebd72ce34607d83acf; Windows manifest SHA bd64bd7de555672e09fa9a176f71138e7d184f6c528310ebaec7024ef83039ea. On-device visual/UI operation remains unverified.

## v0.3.206 appearance attachment limits
- Hair/beard meshes remain rigid, unrigged accessories that follow the existing real head bone. Long strands will not separately deform, sway or collide with the shoulders; larger hair_scale and offsets can still clip the body. A user-supplied appropriate rigged hair asset is needed to make strand bending or weight painting changes; no substitute skeleton is permitted. Female-only playable character remains in effect and other creator sections still await approved models/functionality.
- The offsets are in meters and tuned to this verified playable female skeleton. Porting the presets to substantially different supplied humanoid skeletons requires separate validation. Physical Android usability and release availability are separate verification gates.

## v0.3.206 publication verification — 2026-11-28
GitHub Actions run 46165658216 (Godot Android and Windows) completed SUCCESS. The production signing identity passed the existing release signature verification, and stable release v0.3.206 targets source commit d9033a5ea3dd2429080ff08c500fc28fb2760bbd. Verified public APK Android-DnD-Roguelike.apk size 540581920 bytes SHA256 e95625c6ae8e63dca77dbdda9b7ef53382e2c05ea2d9bcf382b89249a2759969; Windows ZIP Forests-of-Hell-Windows-x64.zip size 544131935 bytes SHA256 44cdfbc5d8343656fc258512de41b1fc0872a275899af368dc41c26e9018f024. Verified public latest/download/update.json and latest/download/windows-update.json: versionCode 227, versionName 0.3.206, exact release download URLs and matching APK/ZIP SHA256 checksums. All 10 local Godot 4.5.1 creator/inventory tests passed. Visual check on physical Android device remains unverified; rigid unrigged hair strands have no independent deformation.

## v0.3.207 hair style-switch regression — local fix validated
- Wavy 1.90/-0.03/+0.03/+0.01 to Short/Braid formerly retained the old coordinates and sometimes appeared at ground level. New per-style profiles and stable head attachment resolve the local repro, including same-frame position and saved UI values; physical Android confirmation remains outstanding.
- Rigged strand dynamics remain unavailable for unrigged supplied hair; user may further fine-tune different static hairstyle silhouettes via XYZ and Size. No geometry/texture/skeleton substitutions.

## v0.3.207 publication verification — 2026-11-28
GitHub Actions Godot Android and Windows workflow run 46169088954 completed SUCCESS, including production signing/identity verification and stable release publication. Release v0.3.207 targets source commit ae74b31d604c80c733c1b014f610fbbdb0e4cdb7. Verified public Android-DnD-Roguelike.apk size 540590301 bytes SHA256 cef2fe3d8a205b551a37dbe9a2d3aac2f3bc16f96135271e72f51784a48063c8 and Windows ZIP Forests-of-Hell-Windows-x64.zip size 544138520 bytes SHA256 a6a9d46144a1c788649a02d3362bdae00872f1bc868f063f7a02ebae48ca6512. Verified both live /releases/latest/download/update.json and /releases/latest/download/windows-update.json return versionCode 228, versionName 0.3.207, matching exact public release URLs and checksums. Local Godot4.5.1 11/11 regression smokes and 1673x940 GPU screenshots passed. Physical Android device/touch and walking hair behavior remain unverified; supplied hair is static and rigidly follows the real head bone. No original skeleton, bone maps, animations, texture quality or source GLBs changed.

## v0.3.208 QA limitations
On-device touch/color picker and actual physical Android GPU visual/color accuracy remain unverified. The inventory_pause_and_blend_smoke reported its expected success marker but also dummy renderer null-material and leak errors on headless exit; investigate independently. Tint multiplies existing textured hair albedo, so selected hex color may not match a flat swatch exactly.

## v0.3.209 verification remaining`nPhysical phone color-picker popup visibility, landscape scaling and color reproduction remain unverified. Existing inventory pause headless renderer cleanup errors persist. Current preset names are universal; no per-race policy is implemented or approved yet.`n
## v0.3.210 real PC lock blocker
Actual installed G:/ChatGPT Projects/Forests of Hell/Forests-of-Hell-PC.exe is held open by Windows System PID 4 (Restart Manager); no game process was visible. Local recovery from checksum-verified v0.3.209 ZIP timed out safely before modifying either game file, despite new retry logic. Windows restart may be necessary to release the kernel lock; do not force-stop System. Fresh v0.3.210 updater is locally tested in temporary fixtures but has not yet replaced the currently locked local executable. Existing unrelated headless rendering cleanup warnings persist.

## v0.3.210 lock recovery status
The locked executable did not need replacement: installed SHA256 matched the v0.3.209 archive. Changed-files installer updated the PCK in place, exit 0; both installed files now SHA256 match v0.3.209 ZIP and backups remain. The kernel EXE handle itself may persist; changes to EXE bytes in future releases will still require Windows to release the lock (potentially after reboot). Automated end-to-end production updater test pending.


## Ears v0.3.211 — 2026-11-28
v0.3.211: Ear/body texture seam color is approximately balanced from sampled albedo, not guaranteed invisible on every skin tint. Body skin and underwear share one baked material: Skin Tone picker currently tints embedded undergarments too; needs separate user-supplied skin mask/material to avoid. Rigid ears have no independent deformation. Source group-to-name mapping inferred from spatial layout; device/side-view QA pending. Known dummy-renderer cleanup warnings on 3 headless tests.

## v0.3.212 outstanding device/visual checks
- Ear rotations use per-ear inner AABB edge for hinge approximation, not artist-authored custom connection pivot; hair/rig head attachment and all source faces remain. Exact final ear-to-head seam, direction of sign conventions and natural baseline fit require user/device approval and possible manual per-style adjustments.
- Preview camera right-drag requires desktop secondary pointer input. The existing single-finger mobile drag still rotates the preview, and zoom remains wheel-controlled on desktop; mobile gesture redesign was not requested.
- Existing shared body/undergarment albedo tint limitation and 5 older headless Godot dummy-renderer cleanup warnings persist.
- User reports Windows updater fixed separately; this update made no modifications or claims about the fix. Physical Android navigation/fit and signed release/download/update manifests are pending verification.

## v0.3.212 verified publication — 2026-11-28
Godot Android and Windows workflow 46189993001 completed SUCCESS on source commit e54f612ad5036358f0c73e992c8d53ec6601d627. Production export, Windows package, APK production signing identity, artifact upload and stable release all succeeded. Release v0.3.212 targets that exact commit; APK Android-DnD-Roguelike.apk 557830282 bytes SHA256 c03d19d81153989b14e3a616f0978e7f079f39aa442aa9313355ef2fb31d8c6e; Windows ZIP Forests-of-Hell-Windows-x64.zip 561311813 bytes SHA256 12904b28b6810062813371d7030bed7ccf1f3fe15f434aea46557378489091fc. Verified both live releases/latest/download/update.json and windows-update.json HTTP200, versionCode=233, versionName=0.3.212, versioned v0.3.212 asset URLs and matching APK/Windows SHA256. 16/16 local Godot regressions exit0, 5 previous dummy-renderer cleanup errors with success markers. User-reported Windows updater resolution is outside this release; updater sources unchanged. Physical Android and manual drag/ear seam approval remain unverified.

## v0.3.213 PSD UI outstanding verification
New artwork/typography reviewed in a 1673x940 Windows landscape OpenGL capture; current Android portrait aspect still letterboxes by existing _fit logic. Android physical touch/text scale and readability pending. Other creation pages outside Appearance and Makeup/Eyes/Body Markings were already placeholder logic; a visual reskin does not implement missing classes, morphs or other mechanics. Male gender selection remains a display preference pending a user-supplied male rig; source 66-joint female skeleton unchanged. Existing user's vivid red skin tone and very large body settings were detected and intentionally not normalized. Five older headless renderer cleanup errors persist; no updater modification. Game-wide PSD typography adoption later, after approved creator design.

## v0.3.213 verified production publication — 2026-11-28
GitHub Actions Godot Android and Windows run 46200519761 completed SUCCESS against source commit 3c93a1065b265f8c2d324283c72eb3d0e7247972: both Godot exports, Windows packaging, existing production APK signing identity verification, artifact upload, and stable release publication passed. Public release v0.3.213 targets that exact source SHA. APK Android-DnD-Roguelike.apk 559712746 bytes SHA256 6bce547f774d430bea078c54201aef104ad2df1d4b6edef993f69da9c9089d41; Windows ZIP Forests-of-Hell-Windows-x64.zip 563152860 bytes SHA256 6fbf406dcaf9aaa5819ca93d28180d94ae5922fb9ecaed045e576d2bde12b772. Both live /releases/latest/download/update.json and /windows-update.json fetched HTTP 200 with versionCode 234, versionName 0.3.213, matching exact release URLs and asset SHA256. Local 17/17 Godot4.5.1 regression suite success with five preexisting dummy-renderer cleanup errors. Physical Android device interaction, landscape/portrait typography and user approval remain outstanding. Unrelated local edits/updater code deliberately untouched.
