# World refactor - start here

Status: refactor phase complete (passes 1–17). User authorized autonomous completion on 2026-12-07. Preserve current behavior; future work should target its owning module. No further automatic extraction is pending.

Current source: G:/ChatGPT Projects/Forests of Hell/ForestsOfHellSource/godot
Current world.gd: 1,409 lines (1,403 at refactor completion) (previous session: 3,631; original: 5,038). world retains shared scene references, compatibility properties/delegates, module wiring, ordered frame/physics orchestration and lifecycle/focus handling.

Ownership:
- world_targeting_controller.gd: Q lock/cycling/hold, indicators and paused target-mode orchestration. world.gd retains thin public delegation methods and shared combat state for compatibility.
- combat_targeting_overlay.gd: QT mouse aiming, previews and confirmation/cancellation input.
- ground_tile_stream.gd: integrated grass/base tile mesh, tile batching/streaming, quality threshold and grass-only screen-space player priority.
- terrain_layer.gd + terrain_ground.gdshader: six-biome map/material and rendering.
- world_spell_visuals.gd: spell impact creation, ground-spell preview rendering and persistent fog/Faerie Fire visual resources. Existing world delegates/accessors preserve current callers.
- world_player_motion.gd: movement/collision/portal stepping, speed/condition application, movement callbacks and facing/locomotion updates.
- world_player_camera.gd: source-rig framing, first-person runtime mesh cache/restoration, camera persistence/input and position updates.
- world_scenery_stream.gd: deterministic forest plan and owned chunk/queue/cache/residency/loading/visibility state.
- world_clock_lighting.gd: clock persistence/ticking/wait/speed, simulation gates, clock UI, illumination/cover/occlusion, source registry and spell-light lifecycle.
- world_rest_recovery.gd: rest state/UI/safety/lifecycle, hit dice, supplies, Arcane Recovery, exhaustion application and rest-resource persistence/spending.
- world_inventory_equipment.gd: inventory/loot panels and transfer integration, equipment scores/armor/speed/visual callbacks, Gnome provisioning and character-sheet assembly.
- world_abilities_controller.gd: general/racial ability menus, availability and dispatch, healing, Divine Sense, Magical Tinkering and Warding Flare; popup/list and sense/tinkering runtime state.
- world_origin_actions.gd: predefined origin identity, Shifter actions/tick/status/source animations and arena outfit controls.
- world_spellbook.gd: spellbook/reaction settings/hotbar, slot choice, cast blockers, rituals and extended cast timing.
- world_spell_targeting.gd: spell-specific choice/target menus, ground aiming and cancellation.
- world_spell_effects.gd: spell resolution, ongoing effects/areas, detection, Shield and spell combat helpers.
- world_player_status.gd: combat persistence, conditions/concentration/perception/visibility, status ticking and hub mana.
- world_player_combat.gd: player attacks, damage/reactions, targeting eligibility and reveal/crouch interaction.
- world_player_presentation.gd: HUD/condition indicators, combat notices and character animation presentation.
- world_player_controls.gd: input entry, pause controls, action selection/catalog dispatch and HUD commands.
- world_scene_builder.gd: scene/character/terrain/light/UI construction; existing parenting and startup order preserved.

Validation and build: docs/world-refactor-completion.md records the 9 individual checkpoints, 155 equivalent bodies, final engine/GPU regression suite and full packaged Shifter/Gnome creator/hub/inventory/attacks/save/reload results. Full local launcher selects World Refactor Pass 17, with existing Playtest Profile preserved. main d20db71, version 0.3.280/build301 unchanged; no GitHub publication.

Known limits: physical Android and exhaustive visual/spell/origin acceptance unverified; inherited shutdown resource warnings and missing compatible test-cleric casting clip remain. Do not change rigs or replace clips to mask that missing animation.

Next task: no pending refactor step. Address the user's next concrete feature/issue in the appropriate module. Historical individual reports docs/world-refactor-pass-2.md through docs/world-refactor-pass-8.md and earlier records remain available. Current regression fixtures: tests/world_completion_smoke.tscn, tests/continuation_validation.tscn, tests/abilities_refactor_smoke.tscn and focused inventory/rest/clock/motion/scenery fixtures.

Current feature baseline: docs/goblin-bounty-baseline.md. bounty_quest_controller.gd and bounty_goblin_actor.gd own the new quest and native goblins; full local launcher now selects Goblin Bounty Baseline. No publication yet.

Latest local baseline: docs/cursor-targeting-hide-toggle.md. Cursor Targeting Baseline includes the complete goblin bounty plus cursor-local Q and C unhide. Targeting owner: world_targeting_controller.gd; hide input/state: world_player_controls.gd and world_player_status.gd. No GitHub publication yet.
