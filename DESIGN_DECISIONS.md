# Approved design decisions and historical boundaries
These are user-approved **design targets**, not assertions that the latest Godot build implements each item.

- **Continuity/publishing:** Existing Forests of Hell repo `main`, Godot Android + PC, no alternative application or branch; changes publish after test with signing/updater preservation. Two modes: Planning and Publishing. Explicit docs-only work commits documentation without a binary version bump.
- **Rules:** 2014 D&D 5e by default; individually approved custom mechanics take precedence and must be identified. Temporary one-second attacks and test combat stats are implementation scaffolding, not full 5e ([combat foundation](docs/combat-foundation-v0.3.184.md)).
- **Mandatory skeleton ownership:** User provides appropriate rig/skeleton. If missing, incompatible or incomplete, **stop development**; no AI-generated substitute, no guessed retarget rig. Do not edit supplied skeleton without approval.
- **Bone maps:** Import **all** provided maps, every bone/mapping, without guessing what can be omitted.
- **Textures:** Development-quality original resolution and channels preserved, no compression/downscale/degradation unless specifically approved for optimization. Keep source assets and import validation.
- **PC:** Mouse movement directly steers camera without right-click; F11 fullscreen; PC auto-updater; loading transition for forest. Source: [PC startup controls](docs/pc-free-mouse-look-startup-v0.3.186.md) and recent `main` commits. Actual device acceptance pending.
- **World time:** 1 real second = 1 game second during active gameplay; explicit sleep/wait may skip time. Design intervals: 8am–4pm direct sunlight, 4–6am/pm and 6–8pm transitional dim/normal according to [world-development.md](docs/world-development.md), 8pm–4am darkness. Shade blocks direct sunlight. Clear weather initially, but support future overcast, rain, fog. Bed in hub should allow choosing an hour. Check current Godot integration separately.
- **Races/visibility:** High Elf, Wood Elf, Drow; darkvision, Drow sunlight sensitivity, canopy shade, unobscured/sneak rules; full trait/rest/magic infrastructure deferred (see [racial backlog](docs/racial-backlog.md)).
- **Inventory:** Equipment/Items/Materials/Quest tabs and accepted reference art; eyes/goggles and wrist slots; test chest with one of each available item, visible accessible bed near training dummy, quest tracking and quantities. UI presence and game integration require separate validation.
- **World/enemies:** Varied forest canopy, dense trees, goblin variants/Fire Beetle and additional D&D forest enemies; sensible spread-out random spawns and appropriate scaling/animations. Never improvise missing skeletons to add an enemy.
- **Performance:** Prefer load staging, caching, culling, material reuse and measured code optimization before proposing any quality reduction.
- **Historical notes:** Older generated rigs and compressed WebP atlases remain historical implementation records, **not approval** to generate rigs or compress new textures.

Source detail: `docs/roadmap-world.md`, `docs/roadmap-asset-pipeline.md`, `docs/inventory-tabs-and-spawn.md`, `docs/racial-backlog.md`.

## Approved equipment visual behavior — 2026-11-27
The confirmed original female leather armor design is the visual reference. The male receives a fitted, anatomically adjusted variant while keeping his **existing user-approved skeleton completely untouched**. In Godot, the same `leather_armor` Body item selects the male fitted model for world and inventory; removing or replacing it restores the underlying original male visual. Armor material appearance stays faithful to the recovered reference. Neither armor should be permanently fused into the original source body/rig.


## Forest terrain/tavern visual standard — 2026-11-27
Ground remains exactly 5×5ft (1.524m) per tile and effectively flat. Six types are grass, dirt, fallen leaves, moss, mud and rocky soil. The base ground is collidable independently from cosmetic tiles, which are batched to protect frame time and can later gain blending/vegetation. Original texture quality and channels are retained. The provided extremely dense grass mesh is not repeated; a separate 4-vertex material-preserving derivative is used, original untouched.
The supplied tavern is an open-roof room, not a complete roofed exterior. Keep that original look in this milestone; do not invent a roof or change character rig sizes to make the entrance work. Scale building independently to provide clearance for a provisional 8ft playable race. Existing arch is approximately 5ft wide around 9ft height; collision opening is 2.1m. Follow with furnishings, services and roof design later.


## v0.3.192 approved decisions (2026-11-27)
- Custom ornate graphical skin rather than Godot flat-color mockups. Keep original actual 3D character GLB in equipment panel.
- Exactly 15 equipment slots: no Ears or Legs; Ranged becomes Secondary; existing saves migrate.
- Inventory opens as a true pause modal, world time and combat stop while menus remain usable.
- Edge-only grass/dirt/leaves/moss/mud/rocky transition with persistent 0-30in in-game blending slider (6in default), no whole-tile blurring.
- Restore saved fullscreen/window state and camera perspective/zoom when playing next time. Assets move Imports -> Review after importing.

## v0.3.193 ground cover
- Asset sheet geometry may be a single mesh; extract full independent clusters by spatial grouping of connected components, preserve original images and source files rather than split every leaf separately.
- Use 40 active decorative ground-cover meshes in instanced draw batches and retain 8 other usable broadleaf variants in the collection. Do not pretend broadleaf foliage is one of 4 still-missing short-grass models.
- Seeded placement with biome palette, natural rotation/scale, modest boundary clustering, no clutter collision. Terrain grid stays 5ft for game rules; refine geometry/material edge without editing source mesh or compromising textures.

## v0.3.194 — reusable visual UI kit
- Purpose-made RGBA nine-slice texture for each scale family (panel, slot, button, tab, header). Opaque rich leather, narrower bronze tooling, distinct active state; don't use panel-corner ornaments for individual 80px slots. Original user fantasy reference images are visual targets, not noninteractive screenshot backgrounds. Source art generator blender/ui_skin/polish_v194_art.py; Godot godot/ui_skin/*.png. Existing SVG retained historically, no longer driving refreshed desktop rendering.
- Hide gameplay HUD while inventory modal is open, restore on close; world remains fully paused. Real GLB character portrait retained; new charcoal/stone stage uses only a 2D backdrop. Missing abilities/proficiencies remain shown as absent until integrated rather than faked.

## v0.3.195 UI visual architecture
- Keep the user-approved Equipment/Items/Materials/Quests interaction architecture, 15 slots, dark leather and sculpted gold/bronze. Use independent purpose-built textures for large scrollwork panels vs compact nine-slice button/slot elements. Use an original static stone stage backdrop behind real 3D player GLB, not a substitute rig. Display only data actually present. Equip comparison derives from compatibility, not stale slot selection. Top bronze status banner is decorative and noninteractive while gameplay paused.

## v0.3.196 user-provided UI source
- Actual approved 1280×1229 user-supplied image becomes authoritative for the Equipment page's bronze/leather material, frame geometry, color and pedestal. Keep source PNG byte-identical and crop without re-rendering/AI approximation. Overlay fully functional Godot Buttons, Labels, item icon controls, stat data and existing player SubViewport rather than flattening working controls into static screenshot. Adapt source right seven frames into eight with source-derived texture while preserving 15 real Equipment slots. Do not propagate new visual treatment to other 3 tabs until individually reviewed. Keep paused gameplay HUD hidden; scenery visible around fully opaque source panels.

## v0.3.204 creator scale correction candidate
- Replaced contaminated cropped UI composites with clean source-derived nine-slice panels/buttons and slider textures. Original 1900x1900 and 1673x940 source images unchanged. Local Godot4.5.1 tests creator_workshop_smoke and creator_v204_scale_smoke pass. Release and physical screenshot QA pending. See docs/creator-scale-v0.3.204.md.

## v0.3.205 Workshop frame hierarchy
Use separate ornate large-panel/action buttons, subdued compact navigation/category frames and plain thin-corner control arrows. Keep orange glow only for current selection. Native engine sliders retain callbacks with independent, visible gold rails. Show source-exact isolated oval stage behind real GLB, never another screenshot fragment.

## v0.3.206 Head accessory fitting
- Always attach supplied unrigged hair/beard meshes rigidly to the original compatible player skeleton's real head bone (female index 5); never fabricate a substitute rig. Match actual per-mesh Godot AABB Y upper bound to head-relative scalp/chin fitting, using original +Z face direction. Use a +Z jaw offset for beard; allow saved XYZ nudge/reset within ±0.25m. Preserve original rig/bone maps/textures, and keep appearance offsets shared across creator, gameplay and inventory.
- Hair/Beard categories use one appropriate right-hand panel with native controls and should not display unused Body card frames. Native slider visual system matches existing gold UI.

## v0.3.207 — Each hairstyle has its own fit; preserve head attachment
- Position and size are **per hairstyle**, stored in existing appearance.cfg, with the currently selected style reflected in the visible XYZ/size UI. Returning to a previous style restores its individual adjustments; selecting an unconfigured different style uses independently measured/default size and offset. Preserve legacy current hairstyle adjustments while migrating.
- Reuse a compatible existing BoneAttachment3D when changing style; only replace the Hair mesh child. Keep correct original source mesh rotation (an attempted 90-degree rotation failed visual review). Never generate rigs or alter the user's original bones, bone maps or textures.

## v0.3.208 hair tint
Color is shared across hairstyles (not per-style), persists in appearance.cfg, and affects Hair mesh only; beard and body remain untouched. Use isolated runtime material overrides instead of editing or recompressing textures. Creator palette offers 12 presets and custom tint.

## v0.3.209 hair color UI`nUse a compact named preset dropdown plus an independent custom RGB color picker rather than a permanently visible swatch grid. Presets have stable names and colors for future race-specific selection; do not gate by race yet. Retain color in saved appearance independently of hairstyle.`n
## v0.3.210 Windows update atomicity and OS locks
Do not kill Windows System (PID 4), reboot without user authorization, silently remove legacy .update-backup files, or overwrite a locked EXE. Wait on exclusive .NET file handles for EXE and PCK after the original game PID closes. Verify staged archive members and destination SHA256; use per-attempt separate backup directory and rollback on copy failure. For persistent system lock, fail non-destructively and explain that a Windows restart may be necessary. Preserve the existing app ID, signing and release manifests.

## v0.3.210 changed-only file replacement
Avoid writing any installed Windows release file whose SHA256 already matches the staged verified artifact, even if the identical EXE remains locked by System PID4. Exclusive wait/rollback applies only to changed files. Final SHA256 must still agree for all release members. Preserve existing save location and backups.


## Ears v0.3.211 — 2026-11-28
v0.3.211 ears: Single shared ear_collection.glb with all six original left/right pairs, two 2048px PBR texture sets byte-identical to supplied originals. Use existing head bone index 5, no new rig. Each style saves XYZ, size, spread independently. Skin tint shared with body, per-ear source albedo color balance as runtime-only material overrides.

## v0.3.212 ear fit rotation, UI, camera
Allow users to adjust ear orientation instead of hardcoded guessed corrections. Both source ear halves rotate rigidly using three editable angles (X Pitch, Y Yaw, Z Roll, +/-5 degrees per click within +/-90), right side mirrors yaw and roll. Per-style ear_rotations are saved, with legacy saves defaulting to zero rotation. Per-side pivot is placed at its inner AABB edge; child mesh is counter-translated to maintain 100% original zero-angle position, skeleton and texture fidelity. Creator: omit four redundant bottom controls, left-drag rotates model, scroll zooms, right-drag moves camera/target vertically in lockstep (no tilt). User reports Windows updater resolved themselves; no changes authorized or performed to updater.

## v0.3.213 PSD-led creator typography
The supplied Appearance Body Screen.psd is the approved composition reference, except the right panel is deliberately shifted right for a larger model view, and the plain PSD text is replaced. Preserve user-authored source RGBA art at native quality; text remains live in Godot rather than baked in. Two SIL OFL display fonts Cinzel Decorative and MedievalSharp, muted antique-gold outline/shadow and procedural glyph grain replace generic serif, without distributing proprietary system fonts. Reusable module limited to creator for now; migration to other game screens later. Keep all underlying Body and Hair/Ear logic and user-supplied skeleton, maps and textures. No unsupported male rig generated.

## v0.3.214 fitting and source asset rules
Never fabricate/modify supplied rig. Correct mislabeled Human/Aquatic models via code mapping and one-time migration that swaps actual per-mesh fitting index/profile, not by overwriting original GLB. Preserve Hair Wavy/Short/Braid user adjustments in private backup, do not commit private config or set game-wide canonical defaults yet. Beard uniform size factor 0.5..3 multiplies original source mesh scale; per-style settings persist. Hair/Beard/Ear selection uses original model-rendered thumbnail images, original PSD track/handle art for all changes; right decorative frame remains fixed and control content scrolls. Six race skin placeholders disabled, two independent editable custom slots saved; no unapproved race mechanics. Animated campfire must use all original supplied 29 independent fire-card animations, original 2048px HD PBR maps, no bones/skinning; one prop outside tavern with flicker light and collider, no damage/rest/cooking.

## v0.3.215 approved decisions. User Sheet1 B12:G34 authoritative; random whole-inch height inclusive of race range and uniform one of six sheet hex skin tones only when newly selecting race/subrace; frame, weight, ear type are sheet defaults, not random. Revisit existing race restores customized values including last selected subrace, never overwrites per-style hair/beard/ear fitting. Incomplete subrace ! means no individual appearance row and inherited parent appearance only, not invented mechanics. Original 66-bone female rig and all bone maps untouched, do not substitute male. Body range expansion preserves existing non-uniform mesh approach; preview auto frames height but manual zoom wins. Original complete Goblin2.5s/Twig2.367s clips play non-looping at source-duration/1.5s rate, no skipped keyframes or modified attack damage/timing; Fire Beetle remains0.48 lunge. Campfire three imported firecard node static scales are corrected from1.0 to0.01 at runtime, source animation and logs untouched, 2048HD textures not modified.

## v0.3.216 animation layering

Preserve exact user-supplied skeletons, complete bone hierarchies/maps, imported GLB animations and textures. Only the original supplied Spine subtree receives the authored attack during moving locomotion; Hips, feet and legs retain the complete original walk/run/sneak animation. Avoid synthesizing attack keyframes or new rigs. Use runtime AnimationTree filtered AnimationNodeBlend2 + TimeSeek + TimeScale and an explicit physics-timed blend because Godot's initial OneShot prototype reported active but did not alter poses, whereas Blend2 was verified against original hip/leg/arm bone rotations. Preserve previous full-body animation when stationary by disabling the filter for Idle. Retain original 0.5sec current player animation, 1sec cooldown, 1.5sec Goblin Warrior interval and all existing hit/damage calculations, movement input, lock-on and pathing. Only player and Goblin Warrior scope; other creatures unchanged. Source/texture resolutions unchanged.


## v0.3.216 non-loop locomotion edge case
v0.3.216 final gait fix: original Goblin Warrior Movement_WalkMale_01_Standard and Running clips import with Animation.LOOP_NONE, despite original player walk looping. Filtered Attack Blend2 now uses an independent locomotion AnimationNodeTimeSeek and per-physics source-duration clock to repeat these unmodified original non-loop clips without changing their imported loop metadata, keyframes, skeleton, mappings, textures or original motion. Test godot/tests/layered_loop_v216_smoke.gd passed: after >2 loops thigh rotation continues changing by 0.108rad and matches same gait phase on cycle repeat (0.0rad), original animation loop_mode remains NONE and all original tracks/bones intact. This fix MUST be included in signed v0.3.216 commit/build; first commit 193fe18 is superseded and not accepted as final.


## v0.3.217 approved constraints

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
Confirmed v0.3.218 choice: small initial installer plus original-resolution downloadable content groups, rather than re-downloading monolithic APK every gameplay patch. Six version/hash-addressed groups per platform, HTTP Range resume and SHA verification; Android native code changes still require same signed APK package identity. Fur selection uses the user-supplied textured GLB source (has UVs+2048px embedded image); plain GLB has no image/UV. Fur remains an opt-in separate tinted material overlay, not new character geometry or user rig. Keep old full releases for rollback.


## v0.3.219 ? Fur normal and inventory visuals (2026-11-29)
Approved v0.3.219: no fabricated item sprites; use original 3D GLBs for weapon thumbnails where they exist, broken-image glyph only for an owned item without matching supplied model. All unoccupied inventory/equipment frames remain blank. Reuse approved creator PSD art for inventory; no skeleton changes. Supplied Bugbear OpenGL +Y normal PNG remains original quality and controls a separate tint-independent Fur Depth value.


## v0.3.220 — Fur shells, fitting room and inventory styling (2026-11-29)
v0.3.220 uses original supplied 66-bone body Mesh/Skin to render 5 undercoat +3 guard shells, not new rig. 1254px RGBA user masks preserve exact bytes and mirror UV to suppress nonidentical source edges. Manual fitting per source variant, original hand bone, optional clip-specific transform and speed; 2H uses primary hand only pending IK. Combat timing unchanged. Inventory uses muted bronze state rather than glowing orange.
