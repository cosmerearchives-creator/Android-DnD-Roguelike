# v0.3.271 — Lightweight Mobile Combat Test Arena and Leather placeholder

## Authorized scope and acceptance
The user approved a first placeholder **Leather Armor** and a dedicated Android-friendly combat testing environment. The test arena must retain full existing player/enemy models, their original supplied rigs/complete bone maps, animations, weapon/equipment systems and combat mechanics, while removing unrelated forest runtime expense. The normal world must remain unchanged in behavior. Rules baseline is **2014 D&D 5e**; preview cosmetics have no AC effects.

## Implemented (source)
- A **Mobile Combat Test Arena** main-menu entry uses `combat_test_arena.tscn` (separate exported scene using the existing `world.gd` combat, input, inventory, spells, status, HUD, animation and enemy AI). If no character exists, it opens character creation.
- Arena mode creates **one 40m x 40m floor** with a newly generated 64x64 muted green/brown texture and four invisible collision boundaries. No source textures are altered. No forest ground shader or 81 terrain chunks, tree/rock jobs, vegetation/debris/ground cover, chunk streaming, weather transitions or shadows are loaded for this area; one simple fixed sun/ambient light remains. Android menu skips expensive forest prefetch until normal forest entry is explicitly requested.
- The arena loads only three existing supplied, full-quality humanoid enemies (66/82-bone authored skeletons), slowly staggered behind the loading screen. Their current AI, weapons, D&D attack mechanics, loot and animation sources are reused unchanged. They automatically replenish up to a three-enemy cap; alternate humanoids show placeholder leather. Enemy AC remains the existing 2014 Bandit AC 12, which matches Leather Armor + Dex 1.
- **Rigid leather placeholder**, seven bone-attached pieces: tapered leather vest, thin chest trim, belt, two shoulder guards and two forearm cuffs, using a handful of Godot primitive meshes and simple materials. Equipped `leather_armor` shows the placeholder on compatible existing player models. An **arena-only visual-preview button** in the pause menu can show it without inventory changes or AC effects. Equipping actual Leather still uses existing 2014 armor AC rules.
- The arena does not write forest HP/combat, time, rest or quest state. Real inventory actions may persist as normal; the visual-only preview does not. Main Menu exits normally; re-entering the arena starts a fresh combat test.
- No tavern, trees, weather scenes, environmental audio/particle effects or decorations are added.

## Mandatory asset and skeleton gates
- Supplied currently playable **female and male 28-bone quad bodies** were examined. Both contain the required Hips, Spine1, Spine2, Arm and ForeArm bones with valid rest transforms and parent links. Current enemy source models use **66 and 82 supplied bones**; all seven rigid attachments were tested against both without modifying the complete bone set, original rest poses, parents, skin weights or mesh materials. Repeated equip creates no duplicates, unequip hides all pieces.
- Older skinned leather GLBs use **66 and 84 bones**, not equivalent to the current 28-bone quad bodies. Those incompatible skinned armors are **not remapped, imported as substitutes, modified or claimed compatible**. The placeholder uses only rigid attachments on the compatible already supplied bones, with no new skeleton. Future deforming/skinned final armor still requires the user's appropriate compatible rig and full bone maps.
- **No GLB, FBX, original animation, bone map, head asset or source texture/PBR file changes. No compression, transcoding or downscaling of any user-provided asset.** The only new texture is the generated 64x64 test floor as requested, allocated at runtime, not a replacement for existing terrain.
- Existing 2014 armor AC, penalties, proficiency restrictions and HUD combat controls are unchanged.

## Verified local results
- `ARMOR_RIG_AUDIT_PASS`: both original current quad skeletons contain 28 correct bones; rest transforms and ancestry checked.
- `LEATHER_PLACEHOLDER_V271_OK`: exact 28,28,66,82 supplied rig validation, seven attachments each, no bone-map mutation, reusable show/hide and no duplication.
- `MOBILE_COMBAT_ARENA_V271_OK` on mobile-simulated and PC Godot 4.5.1 paths: 64x64 arena ground, four walls, no forest terrain/scenery/ground cover, fixed no-shadow lighting, supplied player rig, three enemy spawns with full AI and leather preview, original inventory unchanged, no writes to preserved forest combat/rest/time/quest sentinel files.
- GPU-rendered OpenGL compatibility preview at 960x540 on Stormfather (GTX 1080 Ti) inspected after torso fit refinement; low-poly vest no longer leaves chest protruding. This is *placeholder* fit quality, not final animation-deformation QA.
- Existing `rest_world_v261_smoke.gd`, `stealth_world_v262_smoke.gd`, `character_runtime_v256_smoke.gd`, `inventory_tabs_smoke.gd`, `unified_menu_v244_smoke.gd` pass isolated. The checked-in HUD had an unrelated inconsistent indentation that blocked parsing; one-line syntax repair included.
- Production CI includes the placeholder/arena regression on PC and mobile-simulated paths.

## Remaining release/device gates
- **Real Android GPU memory, FPS, touch controls, combat feel, armor clipping through animations, physical device loading and signing/update manifests** must be verified after a successful build. No performance measurements from an actual phone are claimed.
- This is the *first* leather placeholder only. Chainmail, plate and remaining armor representations are deferred. The 64x64 floor is deliberately simple; armor source skins have **not** been replaced.
- Version candidate: `v0.3.271`, Android `versionCode=292`. CI build/release verification and physical phone validation pending until separately confirmed.
