# v0.3.244: unified UI and deterministic chunk streaming

## Shared PC and Android interfaces
- One approved `res://menu_landscape.png` background and one main-menu geometry: 350px maximum width, 48px buttons, 34px title, 18px subtitle, seven-pixel spacing. Responsive to 1280x720, 1600x900, 1024x576, and narrower landscape displays without separate Android layout choices.
- Existing landscape inventory uses the same desktop UI on Android and Windows. The user's direction is that all visual interface screens remain identical except touch-only gameplay controls, with no additional Android-specific visual simplifications unless expressly authorized.
- Existing Android device-quality settings, platform input behavior, updater implementation, and diagnostics remain available; this update does not change or remove them.

## Chunk-based world loading on PC and Android
- Existing original 415 scenery placement specifications generated deterministically with seed 812 from the same 260 tree / 160 rock attempts, plus tavern and campfire. The actual accepted count remains 415.
- Partition into 24-meter square chunk coordinates. Startup activates only the surrounding three-by-three scenery chunks (60 objects at spawn in the local smoke test), with unload hysteresis and a shared incremental frame budget of 8 objects / 2.5ms. Distant tree, rock, tavern and campfire 3D nodes and collision shapes are actually removed from the tree and freed, not merely hidden; reentry recreates the same scene, transform, rig/asset, and collider.
- Same streaming strategy for PC and Android; references held for source PackedScenes and deterministic placement records are deliberately not deleted, so reloads do not require re-downloading or re-importing GLBs.
- Ground plane still has the original single inexpensive 220m square physics collider for uninterrupted player collision. The visual ground is a single MultiMesh of up to 81 streamed PlaneMesh instances. Boundary tiles are clipped exactly to -110..+110m. The existing terrain shader, color/normal/ORM textures, biome map, blend-inch control and grid placement are unchanged.
- Ground-cover 40 original source mesh variants and their 1666 full-quality placements retain the same seeds, meshes, full-resolution textures and transforms. Instances are selected by the same 24m chunks and packed into at most 40 draw batches (one per source variant, NOT one per chunk). Offscreen transform buffers are discarded on a chunk change; nearby batches are rebuilt when the player returns. The current detailed 170x105-foot area fits into the nearby 3x3 window, so all 1666 groundcover placements can still be visible at initial spawn. This is intentional visual fidelity, not failed streaming.
- Enemies already use their own roaming spawn/despawn and animation sleep system; this update does not remove their AI or reset quest progress. World state/user saved items, inventory, fitted weapons, class/race definitions and original asset content are left untouched.
- Current world is still bounded to 220x220m. This is spatial streaming of existing deterministic content, not yet procedural generation of an unbounded world. No promises of infinite world generation or streaming source files from the network.
- Dynamic chunks are processed within the existing frame-budgeted world loading pipeline, preserving the mobile loading barrier and startup checkpoints. After entering gameplay, chunk checks continue during physics updates and scene instances load on demand. Source game scripts share behavior across devices.

## QA and release gates
- `res://tests/unified_menu_v244_smoke.gd`: same compact layout for PC/mobile at 1280x720, 1600x900, 1024x576.
- `res://tests/chunk_streaming_v244_smoke.gd`: both FOH_TEST_PC=1 and FOH_TEST_MOBILE_STARTUP=1, world 415 authored positions, 60 nearby instantiated, travel to x=100m releases origin chunks and GPU vegetation, return recreates tavern at its original position, 40 source variants and one clipped ground render batch, no ground outside the collider.
- Updated legacy full-world, mobile-performance, world-diagnostic and ground-cover tests verify residency instead of demanding all instances upfront; old enemy/creator/loot/inventory tests retained.
- Mandatory v0.3.244 release gate forbids recreating any of 12 SHA-verified original large Android/Windows content packs from v0.3.227/228. This is a code-only change, not another ~2GB asset download.
- Local Godot 4.5.1 headless tests check logic, not actual rendered visual quality. Physically verify PC and Android menu proportions; ground seams, terrain rendering, chunk edges, travel hitching, GPU draw calls, and exact on-device frame rate before declaring visual/performance goals final.

## Out of scope
- User's separate at-the-computer tasks: death animation creation and selection of the final hit SFX. No skeleton, animation, weapon source or sound file was modified.
- New areas beyond the original 220m world, persistent modifications to generated/destructible scenery, and complete game save/load across arbitrary procedural world chunks will require a later design.
