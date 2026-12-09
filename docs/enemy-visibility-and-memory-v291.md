# v0.3.291 — Remove old enemy line-of-sight visual hiding and audit RAM hotspots

Approved December 8, 2026. Do not visually remove enemy/object models solely because the player cannot see them under game-mechanics line-of-sight; preserve conservative mobile memory budgets and source assets.

## Source changes

- `godot/world_player_status.gd`: the periodic 0.30 s enemy visibility refresh now keeps enemy bodies visible instead of assigning `_player_can_see(target)` to `target.visible`. Lighting, obscured sight, raycast cover, stealth/invisibility remain available to separate targeting/combat logic. No rework of 2014 5e game rules was approved.
- `godot/enemy_spawner.gd`: Android distant-animation sleep pauses or throttles animated rigs but **never sets CharacterVisual invisible**; corrects previously invisible state even if the sleeping flag did not change.
- `godot/hub_v1.gd` and `godot/world_scene_builder.gd`: mobile distant heavy scenery selection depends on player proximity and bounded residency only, not on the camera's facing direction. Turning around does not remove a group from eligibility. The one/two/three heavy-group RAM cap at increasing draw distances, one-group-per-update behavior, hysteresis, chunk streaming and previously approved 20–100 m draw distance remain.
- Tests: `tests/mobile_enemy_visibility_v291_smoke_cli.gd` with `tests/v291_visibility_harness_local.gd` checks invisible→visible body, distant mobile visual revival, already-sleeping revival, and retained animation sleep. Existing `tests/mobile_draw_distance_v290_smoke_cli.gd` checks preferred group selection remains unchanged after 180° camera rotation. Both added to signed release gate through `scripts/local_release.py` where applicable.
- No source assets, skeletons, texture maps, or signing keys modified.

## Asset/memory triage

**Real Android evidence from earlier investigation (2026-12-07):** a Galaxy A15 running Android 16 with ~3.6 GiB RAM had the hub process killed by `lmkd`, with foreground RSS about **1,530,512 KiB** and swap about **238,548 KiB**. That was a reproducible low-memory kill, not proof of a Godot crash.

**Existing isolated headless measurements:** asset-only source import initially measured cow model allocation delta about **385 MiB**, hay wagon about **193 MiB**, maul about **163 MiB**. These are static allocation deltas under Godot on Stormfather, **not** on-device RSS or a sum of all concurrently loaded models. v290 integrated native hub before distant groups ~**601 MiB**; farm loaded ~**1,180 MiB**; returning to center ~**601 MiB**; blacksmith group ~**748 MiB**. These values depend on test process and imported/cached resources and are not comparable to physical-device system RAM.

**Current source file measurements:**

| Path / asset | Source size |
| --- | ---: |
| `assets/hub_v1/farm_cow_source.glb` | 70.80 MiB |
| `assets/hub_v1/farm_cow_source_texture_0.png` | 51.15 MiB |
| `assets/hub_v1/hay_wagon_source.glb` | 41.86 MiB |
| `assets/hub_v1/two_handed_maul.glb` | 26.29 MiB |
| `assets/armor_preview_local/valkyrie_nine_piece_texture_trial.glb` | 222.93 MiB |
| `assets/weapons/handaxe_1.glb` | 91.72 MiB |
| `assets/weapons/warpick_1.glb` | 86.46 MiB |

The cow PNG is **8192×8192 RGB**: an 8-bit RGBA decoded copy would require **256 MiB** before any compression or mipmap overhead. This is a format illustration, not a measured GPU allocation. The active hub has three instances of one cow source resource; that does not imply three separate full copies of each texture. Larger source files like the Valkyrie armor trial and oversized weapons may be loaded only in preview/equipment contexts and have not been demonstrated to be resident during ordinary hub play.

## Remaining risks

- **Farm is the clearest measured heavyweight**: three cow instances and a hay wagon with high-resolution original maps. Audit imported GPU residency and live Android memory before optimizing it.
- High detail draw-distance choices can intentionally load multiple heavy groups (up to three), increasing the chance of low-RAM crashes. Default Android Performance still permits one resident heavy group, so buildings may be absent or swap when walking between areas even though camera-facing gating was removed.
- Legacy perception rules still affect combat/target acquisition; only their *render visibility* side effect is disabled. Source transparency/occlusion by real mesh geometry is not bypassed.
- No texture resampling, lossy compression or mesh downgrade without explicit approval. Real device FPS/RAM and exact visibility acceptance need playtest on a phone.

Release: v0.3.291, build 312 after Stormfather one-take pipeline confirms hosted Android+Windows artifacts; this file is source documentation and does not itself prove publication.

## Same-release addition: Entire farm removed from playable hub (user request, December 8)

The user subsequently directed removal of the **entire** farm. The previous release run was stopped while it was still validating; it had not signed or uploaded v0.3.291. The final candidate now includes this change.

- Deleted every farm runtime instantiation and streaming entry from `godot/hub_v1.gd`, including all **three cows**, the **hay wagon**, the **38-section pasture fence**, its **four collision walls**, and the **CattlePastureApproach dirt path**. Former pasture area reverts to the existing shared grass ground. No phantom collision walls or farm-specific ground remain.
- Removed the unused farm source-path constants, `_farm_loaded`, the farm-specific geometry-bounds helper, and the obsolete `_merchant_and_farm()` aggregator. Both normal and scenery-only hub now build the existing `_merchant_house()` directly. The separate **merchant house**, blacksmith area, Vaelith, portal, bounty board, training dummies, grass and hub **perimeter fence** are preserved.
- Mobile hub streaming now considers only the blacksmith and merchant zones, with all previously authorized memory caps and 20–100 m draw-distance settings preserved. Neither camera direction nor the former farm coordinates can schedule cow/wagon resources.
- Regression tests verify the normal scenery hub has zero farm nodes/paths and the mobile hub never instantiates them, including when walking through the old farm coordinates; merchant PBR maps and minotaur rig remain intact.
- Measured after removal on Stormfather (headless): **475 MiB** for standalone eager hub scenery; **279 MiB** initial standalone streamed scenery, **426 MiB** with blacksmith loaded, **328 MiB** with merchant loaded; **797 MiB** for integrated full hub with remaining groups eagerly loaded; native streaming integration **601 MiB** initial, **748 MiB** with blacksmith and **650 MiB** with merchant, returning to 601 MiB at the old farm coordinates. These are different harnesses; compare only within a single test, not as matched physical Android RSS.
- **Asset preservation and download stability:** Original cow, hay wagon, texture and rig files are retained on disk as archived source assets, without being referenced by runtime code. The historical `godot/assets/hub_v1/active_hub_models.json` snapshot is likewise retained unmodified because editing this non-runtime metadata inside an existing character pack would invalidate cache fingerprints and trigger another approximately 0.6-GB pack download. The authoritative current runtime is `godot/hub_v1.gd`; this appendix supersedes the old asset registry's farm entries. Existing pack contents are *not* evidence the farm still loads into memory.

This removes the largest measured expensive hub group; it does **not** establish physical Android peak RSS or FPS after the change. Retain original assets for possible future use; no lossy texture/rig changes were authorized.
