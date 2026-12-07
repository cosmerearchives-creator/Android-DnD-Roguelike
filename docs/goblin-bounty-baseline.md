# Local goblin bounty baseline — 2026-12-07

Status: implemented, engine/GPU/standalone PC tested. Local delivery only. Publication is a subsequent user-directed step.

## Player flow

At the existing hub bounty board, press E (or tap the nearby interaction button on touch controls). The black/gold panel reuses the creator's Fantasy theme fonts and colors. Accept Goblin Trouble to activate the existing ON portal model; acceptance does not teleport. Approach the portal and press E to enter the dedicated 40 m combat area. Exactly three goblins independently choose between the two new supplied models. They start at (-13,-11), (13,-11) and (0,13), with 26–27.3 m separation, and hold position before detection. The struck goblin responds to a ranged pull while the untouched guards stay separate. No replacement/ambient spawns or range-based despawning occurs in this encounter.

Track three unique defeats; the third starts a three-second real-time gameplay countdown. Return automatically to the normal hub at (8.5,0,5.1), just in front of the portal. OFF model is shown, ON hidden. The landing is outside the solid portal collision. No healing, class-use recharge or inventory reset is granted by scene transitions. Pause/loading suspends the countdown.

Bounty acceptance, variant choices and defeated slots persist per current character owner in user://bounty_quest.cfg. Reloading a partial encounter spawns only its remaining slots. An interrupted completed-return state resolves safely to the hub/off portal. A new character does not inherit another character's bounty. This initial bounty is available/repeatable for testing; future eligibility triggers, rewards and additional quests remain undefined rather than invented.

## Assets and combat

- Ironclaw Goblin Queen source SHA256 d5ec30f6bcf8cfbf9a147afc54059fef1c1e417476d78d187c1d8a9ba4e051f1.
- Goblin Razorclaw source SHA256 c6a8f65780dda09c0159b8b46e1e74b01c286093e26e2c8de8f16d41990cd5ca.
- Files copied byte-for-byte from the two requested Downloads GLBs into assets/quest_creatures/ironclaw_queen.glb and razorclaw.glb. Original Downloads files retained. The new folder avoids the existing legacy goblin export exclusions; retired goblins were not reintroduced.
- Every model retains all 28 source joints, source-to-import name mappings, hierarchy, rest transforms, skin binds and valid normalized vertex weights. All 56 tracks in each Walking, Running and Triple_Combo_Attack clip retained. No borrowed skeleton, retargeted attack or replacement clip. Runtime loop settings duplicate each instance's animation libraries and preserve the source resource. No idle/death clip was supplied: idle holds the supplied walking pose and defeated goblins use the existing removal path.
- Each model's original 2048x2048 color, normal and combined metallic/roughness PNG is retained with matching pixel hashes in the imported resources. All six texture maps are lossless, without resizing or quality reduction. Automatic mesh LOD generation and mesh attribute compression are disabled for these new imports; immutable animation tracks are retained.
- Reuses ordinary low-level Goblin Warrior numbers: AC15, HP7, STR8 DEX14 CON10 INT10 WIS8 CHA8, speed30 ft, attack+4, slashing1d6+2, darkvision60 ft, existing size/XP fields. Attack label Claws matches the supplied visual, with the same combat numbers. Native full 4.33-second combo completes at authored speed; the shared six-second action budget and encounter attack interval are six seconds. No new weapon attachment or loot/reward feature.

## Ownership and integration

New bounty_quest_controller.gd owns state, proximity interaction, themed UI, encounter progression and timer/return. New bounty_goblin_actor.gd validates/instantiates native models into the existing enemy AI/targeting/damage system. New goblin_bounty_area.tscn sets bounty_area_mode independently of combat_arena_mode, preserving normal character HP/rest/clock/save identity instead of using disposable test-arena recovery. world.gd only gains mode/controller wiring and startup routing; now 1409 lines. world_scene_builder.gd creates the normal arena ground and bounded enemy container without legacy ambient setup. It also correctly looks up the world-owned arena floor through game.find_child, so the integrated grass tile replaces its visual floor. Scenery and spell-area guards recognize the bounty area. E prioritizes nearby board/portal interaction and retains corpse search otherwise. Quest UI participates in mouse/pause handling.

Enemy-spawner hooks are restricted to native_bounty/encounter_only, plus an enemy_defeated signal emitted once through the existing defeat path. Existing enemies and training dummies retain their behavior. New tests: tests/goblin_bounty_flow.gd and tests/goblin_asset_gate.gd. QA snapshots, source-audit.json, scripts, screenshots and logs are retained in the local Goblin Bounty QA folder.

## Verification

- Godot4.5.1 final editor/import passed without script errors. git diff --check passed on changed production files.
- Complete lifecycle passed headless and NVIDIA OpenGL. Checks E/cancel, creator styling, inactive portal rejection, acceptance without teleport, accepted/reloaded state, duplicate accept prevention, exact population/stats/spacing, separated aggro, individual ranged pulls, uninterrupted source attack, HP/rest-resource continuity, no replacement spawns, unique kills, partial reload, three-second return and hub landing/off state.
- Final standalone NVIDIA lifecycle test passed using ordinary player attack rolls/damage and the real defeat API: 3, 1 and 4 attack attempts defeated the three goblins. Enemy AI is deliberately stepped/frozen at assertions and action cooldowns advanced in the fixture; this verifies combat integration, not encounter difficulty or a manual playtest.
- Final standalone NVIDIA asset gate passed for both models: all joints/hierarchy/rests/skin binds/weights, all tracks/clips, full dimensions and exact imported pixels for every texture channel. Rendered idle and attack frames visually inspected: textured, grounded, no obvious deformation or missing materials. Board menu and returned portal landing screenshots also inspected.
- Existing NVIDIA continuation integration passed: targeting/input/action preferences/resources, VFX, fitting, portal stairs and grass quality. Focused inventory/equipment/desktop-mobile loot and rest/recovery regressions passed headless.
- Standalone Gnome menu -> creator -> full hub -> inventory -> normal dummy combat -> menu -> saved hub passed, retaining original staff and rig. The standard full-game entry remains available; this is not a quest-only or test-room build.

## Local delivery and limits

Full build: C:\Users\thebl\Documents\ChatGPT\Android DnD Roguelike\Forests of Hell - Full Local PC Build\Goblin Bounty Baseline
PCK: 669,222,016 bytes; SHA256 CC13C5562771E68B78E386C4CA318D8AEE027AE4D4BFF88505CA3F17BA5D97A4.
Compatible Windows EXE reused unchanged. Standard Play Forests of Hell.cmd points here after all gates passed; previous builds and existing Playtest Profile retained. Version 0.3.280/build301 and main HEAD d20db71 unchanged. No commit, push, GitHub release or updater publication.

Physical Android, performance/thermal tests and user acceptance remain unverified. Existing shutdown ObjectDB/RID/resource warnings and missing compatible test-cleric casting clip remain separate issues. No new source skeleton/material blockers found. Broader GitHub/workflow cleanup and reconciliation of unpublished local work remain the next discussed stage before publication.
