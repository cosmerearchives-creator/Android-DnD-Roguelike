# v0.3.257 — Condition and General Combat Abilities implementation

Date: 2026-12-01. Source candidate for Android and Windows. The 2014 D&D 5e ruleset is the baseline; a round is adapted to six real-time seconds, and standing up takes three seconds of movement. User-approved Planning phase was completed before publishing authorization.

## Implemented in source
- All 15 recognized 2014 conditions, independent source and duration records, source-specific removal, timed expiration and opt-in end-of-round repeat saving throws. Status is persisted to `user://combat_status.cfg` for the same character; the world persists and advances active timers only while gameplay is running. No automatic save is invented for effects that do not grant one.
- Exhaustion levels 1–6 cumulatively control checks, speed, attacks/saves, max HP, immobility and death; long-rest recovery helper removes one level when the future designated-rest workflow supplies food/water. This build does not introduce universal resting anywhere.
- Condition rules for actions, movement, speaking and awareness; attack disadvantage/advantage, auto-critical hits within 5 feet against paralyzed or unconscious targets, automatic STR/DEX save failure, restrained DEX save disadvantage, Dodge, and racial advantage against charm, fear, poison, or magic as applicable.
- Live player and enemy attack/damage paths incorporate conditions. Petrified targets resist all damage. Typed racial resistances continue to use original damage rules; no source materials were changed.
- Six-second **shared standard action** budget for player attacks and General Combat Abilities, independent six-second reaction/bonus timer representation; weapon swapping does not bypass the common action timer. Hostile AI attacks also use a six-second action budget.
- Player/AI contested grapple and shove/knock prone, reach and relative size checks, free release, escape, drag penalty and broken grapple on displacement/death. Moving out of reach voluntarily triggers opportunity attacks when a reaction is available; Disengage prevents these.
- Dodge/Dash/Disengage duration six seconds; prone crawling half speed and standing three seconds; HUD General Abilities popup for PC and Android with unavailable actions disabled, countdown labels and a separate Racial feature catalog. Beneficial racial active abilities remain a future gameplay phase.
- Condition statuses display beside player HP with source/DC/duration tooltips. Enemy lock-on labels retain HP; relevant flags and combat outcomes remain evaluated during play.
- Concentration state is exclusive and persisted; each damaging hit requires CON DC max(10, floor(damage/2)); incapacitation/death cancels it. Spell casting itself awaits Phase 8.

## Regression evidence
Windows Godot 4.5.1 headless: `condition_action_v257_smoke.gd`, `world_combat_v257_smoke.gd`, `character_rules_v256_smoke.gd`, `character_runtime_v256_smoke.gd`, `lean_cast_smoke.gd`, `player_weapon_v217_smoke.gd`, `layered_world_v216_smoke.gd`, `enemy_spawn_smoke.gd`, `hostile_races_v217_smoke.gd`, `landscape_mobile_hud_v240_smoke.gd`, `android_world_boot_v229_smoke.gd` and `android_post_ready_v234_smoke.gd` passed in isolated test profiles. Existing headless renderer resource leak diagnostics remain observed. Ubuntu CI, signed APK/Windows ZIP, updater manifests and on-device performance are **separate unverified gates** until GitHub publication is independently confirmed.

## Known limitations and later phases
- Effects depending on sophisticated line-of-sight, sound, concealment, Hidden state, true detection/combat state and dialogue use current limited enemy proximity/visibility assumptions. Deeper integration is reserved for the already-approved stealth/perception phase. No claim that invisible units are fully hidden by the renderer.
- Racial spellcasting, magical sleep application and true class/feat sources are pending. Immunity/advantage hooks exist but require future effect callers to supply their `tags`.
- This build does not add fully functional class/subrace bonus/reaction action exceptions, dedicated teleport/spell animation actions, or the designated food/water rest UI. General action buttons use action cost until those ability-specific exceptions are integrated.
- AI uses probabilistic grapple/shove in melee but not a full decision tree for Hide/Dodge/Dash/Disengage. Creature attack clip playback lengths are preserved; only the action budget changes. The base current world uses hostile *Bandit* stat templates, not full class-level NPC sheets.
- Player action/condition timers are saved; per-enemy conditions are transient in the present non-persistent roaming population and do not survive a world reload.
- Physical Android Normal-world performance remains unverified; no original textures, PBR, animations, skeletons or external content packs are resized or regenerated.

## Source and release
Version `0.3.257`, code `278`. Source files: `godot/condition_rules.gd`, `godot/combat_action_rules.gd`, `godot/creature_combat_stats.gd`, `godot/world.gd`, `godot/enemy_spawner.gd`, `godot/hud.gd`, focused tests, CI gate and documentation. Existing modified `godot/front_menu.tscn` and `godot/project.godot` plus unrelated untracked source assets are explicitly excluded. No claim of successful publication until release artifacts and updater manifests exist on GitHub.
