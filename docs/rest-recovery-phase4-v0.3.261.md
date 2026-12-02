# Phase 4 — Core resting, survival and recharge (v0.3.261)

Rules baseline: 2014 D&D 5e, plus the approved optional sleep-deprivation rule from Xanathar's Guide to Everything. Source implementation: godot/rest_rules.gd, world.gd and inventory_data.gd. Rest is available from the existing in-world pause menu on PC and Android. The approved focus is working core systems, not every advanced interruption/encounter edge case.

## Gameplay implementation
- Short rest: one in-world hour, instantly advanced without running 3600 physics frames. Rest UI allows spending individual Hit Dice with each roll, CON modifier, actual healing and remaining dice shown before the next expenditure. Eligible short-rest resources recharge.
- Long rest: eight in-world hours, with an existing bedroll item, outside immediate danger and with at least 1 HP. Full recovery of maximum HP and long-/short-rest ability resources; recover spent Hit Dice equal to half maximum rounded down, minimum one. One beneficial long rest per 24 world hours.
- Elven Trance: four in-world hours with long-rest benefits, no bedroll requirement. High Elf, Wood Elf, Drow, Eladrin, Shadar-kai and Sea Elf only; Half-Elf excluded.
- Hit Dice: Fighter d10 (current creator class default); complete d6/d8/d10/d12 table stored in character_profile.gd; keyed class-specific pools support later leveling/multiclass wiring. Roll recovery is capped at current effective maximum HP and cannot use exhausted dice.
- Resource backend: register_rest_resource / spend_rest_resource on the world uses rest_rules.gd keyed maximum, remaining uses, and short/long/none recharge metadata. Saves across sessions, room for future racial/class abilities and spell slots; those specific abilities are not yet connected.
- Daily survival: one ration can be removed from existing inventory as one daily food portion; player can drink from existing 0.5 gallon waterskin once from the tracked initial fill. Daily 1 lb food/1 gal water (2 gal hot weather rule available in backend), starvation CON grace days, partial-water DC 15 CON check, exhaustion increments, and escalating sleep-deprivation DCs at 24-hour intervals are processed mathematically through normal gameplay and wait. Fresh character consumption starts at the next 24-hour period, not retroactively when updating an existing clock save.
- Exhaustion recovery: only one level from a qualifying long rest/Trance after sufficient food and water consumption; short rest does not remove it. Existing six-level exhaustion status/penalty engine retained.
- HP and rest state persist using combat_status.cfg and rest_status.cfg, tied to the existing character owner key. Clock persists through gameplay_clock.gd, and rest advances the same timed effects/action cooldowns as explicit waiting.

## Safety, UI and performance
- One shared menu on desktop/mobile shows HP, Hit Dice, exhaustion, consumable amounts and available rest options; explains failed rest checks. Nearby enemies (12 meters), incapacitation, unconsciousness or zero HP block rests; a bedroll gates non-Elven long rests.
- Recovery is instant world-time advancement. No 4/8-hour NPC animation, navigation, streaming, animation or render simulation; source character assets, original bone maps, PBR textures, meshes and animations are untouched.
- Existing unrelated modified local files godot/front_menu.tscn and godot/project.godot were left alone. User:// saves are not cleared. New runtime smoke test backups preserve mutable test save files.

## Deferred and explicitly incomplete
- A waterskin is a finite 0.5-gallon container; world water-source discovery and refill/foraging interactions are not yet implemented. Prolonged wilderness survival is therefore supply-limited; do not call water provisioning complete.
- Only danger checks at rest start are active. Mid-rest encounter/interruption simulation, environmental-hazard exclusions, safe-inn/bed detection and resuming an interrupted rest are deferred. Class/racial individual recharge consumers and spell slots are upcoming phases, not implemented by this framework.
- Sleep/rest advancement is adapted to an instant in-game clock; it does not stage six hours of sleeping animations. More detailed sleep activity bookkeeping is deferred.
- Real handset, manual PC render/input validation and signed release evidence must be tracked separately from scripted local test markers. Historical Windows Godot dummy-renderer resource/RID shutdown warnings remain and can yield nonzero exit status after passing test assertions.

## Acceptance / verification
- Godot 4.5.1 rest_recovery_v261_smoke.gd: class dice, spending/healing, pools, resource recharge, Trance, long-rest interval, exhaustion recovery, survival, and save/load (assertion marker REST_V261_SMOKE_PASS).
- Godot 4.5.1 rest_world_v261_smoke.gd: real world/menu, rest entry, clock advances, Hit Die healing, ration/water consumption, long recovery and cooldown, simulated desktop and mobile-startup paths (marker REST_WORLD_V261_SMOKE_PASS). Local Windows dummy renderer emits pre-existing shutdown leak diagnostics after marker; do not report as clean-exit success.
- CI regression gates integrated into GitHub Godot Android and Windows workflow. Signed Android APK, Windows ZIP, update.json and windows-update.json, changed core pack and unchanged external content packs require GitHub release verification.

## 2014 D&D 5e comparison
Rules accurate core: 1-hour short rests, individual d6/d8/d10/d12 class Hit Dice, CON healing, 8-hour long rests, half maximum Hit Dice recovered rounded down/minimum one, one long rest per 24 hours, full HP/resource recovery, six exhaustion levels, daily starvation/dehydration thresholds, Trance eligibility/duration (approved interpretation), optional Xanathar sleep-deprivation saves. Adapted: pause-menu control, instantaneous in-world time advances, coarse danger radius and trackable supply UI. Incomplete (not alternative rules): renewable water supply, detailed rest interruptions and future individual class/racial/spell recharge wiring. The approved baseline remains the 2014 revision, not 2024.
