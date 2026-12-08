# Forests of Hell v0.3.290 — Per-device draw distance and bounded scenery streaming

Approved 2026-12-08. Mobile screenshots revealed severe hub pop-in under the earlier fixed streaming radii of **19 m load / 26 m unload**, compounded by separate camera clipping and graphics-preset budgets.

## Player controls and persistence

- Main Menu > Settings > Performance adds a native `Draw Distance` slider, range **20–100 meters**, step 5, on both Android and Windows.
- Saved to `user://draw_distance.cfg` on each installation. Does not alter save slots, Essence, model assets, character rigging, textures or existing Android production signing identity. Takes effect on the **next world load**, preventing expensive re-imports mid-play.
- When no slider preference has been saved, the selected mobile preset determines a conservative initial value: Ultra Performance **20 m**, Super Performance **25 m**, Performance **40 m**, Balanced **50 m**, Quality **65 m**. Windows defaults to **90 m**. An explicitly selected slider value overrides the preset's suggested initial value.
- Camera far clipping tracks draw distance + 8 m for the gameplay camera, in both third- and first-person modes. The slider is independent of viewport render scale, enemy-detail presets and UI resolution.

## Streaming, memory and hysteresis

- Native mobile hub now loads heavy model groups when their centers are at most **selected distance + 8 m** from the player, and unloads at **10 m beyond** that load radius. The old fixed 19/26 m thresholds remain a fallback for standalone legacy-prototype tests.
- When more than one distant group is eligible, the hub prioritizes groups in the camera's facing direction and objects very close to the player, preventing loading every out-of-view structure at once.
- To avoid returning to the Android memory-killer, simultaneous source-resolution distant groups are limited to **one** at 20–45 m, **two** at 50–85 m, and **three** at 90–100 m. Only one group is instantiated per streaming update; unloaded groups are allowed a frame for cleanup before another group is loaded. Longer settings deliberately increase RAM exposure.
- Existing authored forest scenery is streamed in 24 m chunks, still time-sliced at a maximum of 2 instances per frame on Android. Active rings are bounded at 0/1/2 on phones depending on selected range, and 1/2/3 on Windows, with an additional eviction ring. Position/scale/material/texture data remain intact.
- **No lower-resolution LOD models were introduced:** original mesh/material source fidelity remains unchanged. A small number of very large hub structures may still swap when camera view changes abruptly, especially at the lowest settings. Further GPU/device testing is needed to tune thresholds.

## Test evidence and limits

- `mobile_draw_distance_v290_smoke_cli.gd`: per-preset 20/25/40/50/65 m defaults, valid slider range, persistence, native hub 40 m camera far 48 m, hub preload 48 m, camera-directed selection, 1-group residency, unloading after reducing to 20 m; headless 40 m example reported **656 MB** Godot static memory.
- `draw_distance_pc_v290_smoke_cli.gd`: default PC 90 m, saved override to 55 m, expected 63 m far clip and PC forest residency tiers.
- `android_hub_world_streaming_smoke_cli.gd` at low-memory 20 m: blacksmith, merchant and farm load/unload with original source models; measured initial **601 MB**, blacksmith **748 MB**, farm **1,180 MB**, returning to **601 MB** on this Stormfather headless simulation.
- Existing scenery module baseline, mobile terrain baseline, phone-quality regression, Super Performance and Ultra Performance loading regressions were updated for the approved distance policy and accepted deterministic 419-scene layout. The legacy Android v236 campfire regression is obsolete because the old tavern/campfire had already been removed; it is not a v290 release gate.
- Physical Android RAM, GPU load, visual pop-in at all settings, and throttling remain **device verification pending**. The game does not auto-detect a safe threshold for every device. Advise lower settings when the phone slows or crashes.

Release verification and signed builds are recorded by Stormfather's `scripts/one_take_release.py` and existing `scripts/local_release.py`.

## Release automation safeguard

While preparing this update, the persistent coordinator's earlier process scan incorrectly interpreted its own `--file scripts/local_release.py` argument as another active builder. It now matches an actual `scripts/local_release.py --mode build|publish` process, with a dedicated positive/negative regression. This repair is part of the same v0.3.290 release; no duplicate signing or source overwrite occurred.
