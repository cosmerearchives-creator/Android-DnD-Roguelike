# v0.3.262 — Playable stealth and Perception foundation (Phase 5 partial)

## Scope and source status
Source implementation on existing Godot 4.5.1 Android/Windows gameplay. This is the first Phase-5 publishing slice after confirming main still contained v0.3.261 without the previously reported Phase-5 source. It is **not** the entire approved Phase 5, nor a completed level-one game.

## Connected runtime
- Reused pre-existing 2014 d20 skill modifiers, advantage/disadvantage, race proficiencies, armor Stealth disadvantages, Halfling Lucky, player/NPC visibility/LOS, darkvision, condition and six-game-second action budgets.
- Added shared stealth_rules.gd: passive Perception with proficiency, expertise and +/-5 advantage; contested Hide/Search detection; sight-based Hide eligibility including dim light and basic natural cover; separate sight/hearing checks; event-driven noise ranges and awareness transitions.
- General abilities now expose Search as a standard action, plus actual Hide as a d20 Dexterity (Stealth) action. Hide can fail to avoid individual observers' passive Perception; it is not invisibility. Crouch remains separate, slower and quieter. Armor imposes Stealth disadvantage; remaining action cooldown, roll and Hidden status are visible.
- Player Hidden state and rolled Stealth total save in the existing combat-status owner record. Attacking reveals position on hit or miss and emits noise, without changing authored animations.
- NPCs compare passive Perception to each player's Hide roll and retain their own detection result; blindsight bypasses ordinary visual obscurity. Sight, cover and light changes reuse existing world logic. NPCs move toward the last heard/seen location and enter suspicious/searching/detected states, with action-cost Search and limited opportunistic Hide. Low-cost hearing events from walking, sneaking, running and attacks are radius/occlusion gated and cannot grant visual sight. Deafened cannot hear noise.
- Player passive Perception is included in the character sheet. Active Search can expose a visually reachable hidden enemy when the roll meets its Stealth result. Enemy concealment respects player passive Perception and Search results.
- Existing light, NPC AI, action/reaction, clock speed, inventory, art and platform HUD are reused. No model, rig, bone map, animation, original-size texture, material or external content pack is modified.

## Rules comparison
- **2014 D&D accurate:** Wisdom (Perception) and Dexterity (Stealth) checks, proficiency/expertise, passive +/-5, armor-induced disadvantage, Hide/Search actions, Stealth versus observer Perception, ties favor detection, visual versus auditory senses and attack revealing location.
- **Real-time adaptations:** six game seconds per action at 1x/2x/3x, automated awareness timers and sound events, Hide HUD indicator, NPC Search scheduling.
- **Custom tuning:** sound radius by action (8ft sneak, 20ft walk, 45ft run/jump, 80ft attack; walls halve range), twelve-second NPC last-known-location window. These are approximations, not official D&D sound distances.

## Deferred and known limits
- Complete first-round surprise determination and Bugbear Surprise Attack integration remain unimplemented. This is PARTIAL Phase 5.
- Full NPC tactics, all spell/attack noise events, nearby enemy state UI, precision per-target light checks and racial special Hide eligibility (Lightfoot larger-creature cover, all Mask of the Wild conditions) need further work.
- NPC observer awareness is transient across respawns; player Hide roll persists, but prior observer instances do not.
- Active Search illumination disadvantage currently uses light at the player. Advanced per-target senses, monster-specific hearing advantages and weather need refinement.
- Actual phone Normal-mode stability/performance and full graphical Windows verification are NOT established. Historical headless dummy renderer cleanup warnings remain separate from asserts and exit code.

## Testing and publication requirements
- New stealth_rules_v262_smoke.gd checks passive/proficiency/expertise, advantage, Hide, hearing, awareness and action metadata.
- New stealth_world_v262_smoke.gd checks world HUD abilities, Hide/Search, roll/action, saved state and NPC hearing in PC and simulated-mobile configurations.
- CI adds these checks before both exports and retains all existing regressions. Publication requires separately verified signed APK, PC ZIP, updater manifests and content-pack reuse.
