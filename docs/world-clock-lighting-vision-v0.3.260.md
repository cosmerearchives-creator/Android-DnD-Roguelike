# v0.3.260 — Phase 3 World Clock, Time Scale, Lighting and Vision

## Approved rules and implemented scope

- World clock starts at Day 1, 8:00 AM; progresses only during active gameplay, 1 game second per real second at 1×, 2 at 2×, 3 at 3×. Pause, inventory, minimize, scene loading and offline time do not progress. Clock saves independently of combat under the current character owner key; includes day number and restores selected speed.
- Action, bonus, reaction and condition/concentration timers use accelerated game time. Animations, movements and physics use real-time. Enemy attack animation completion no longer gates action cooldown, allowing newer attacks to interrupt animations. PC and Android gameplay HUD cycle 1×/2×/3×; the pause menu also has a selector. Attack timing is six game seconds, so 6/3/2 real seconds.
- Natural lighting: Darkness midnight–4 AM and 8 PM–midnight; Dim 4–8 AM and 4–8 PM; Bright 8 AM–4 PM. Gradual visual lighting, discrete D&D illumination mechanics. Tree-canopy shade is Dim in daylight, direct sunlight is absent under cover. Current weather is clear only.
- Racial darkvision is derived from accepted racial profiles: 60 ft normally; 120 ft Drow and Deep Gnome, no added Darkvision to original Volo's Firbolg. Actual darkness is interpreted as dim, and dim as bright within range, not through magical darkness. Reduced-saturation viewing in darkness is a budget-conscious visual approximation; it is not yet a full localized darkvision shader.
- Drow Sunlight Sensitivity imposes attack disadvantage when attacker OR target is in direct sun. A HUD sunlight status indicator is visible when the player is directly exposed. Vision rules support Perception disadvantage and NPC darkvision/blindsight via source stat blocks; an actual active Perception-check UI is still deferred to the stealth/perception phase.
- Unseen enemies are visually hidden, auto-target/lock chooses visible enemies, player and NPC sight use distance/obstacle checks, unseen attacker advantage and unseen defender disadvantage, and full cover prevents manual attacks. The visibility refresh is staggered at 0.3s; real Android GPU and AI profiling remain pending.
- Artificial-light mechanics catalog: candle 5/5 ft, torch 20/20, hooded lantern 30/30, bullseye lantern 60/60 cone, Light cantrip 20/20, Daylight 60/60. Mechanical light registry accepts future held/dropped/placed sources and checks obstruction. Nearby campfire is registered as a 10/10 ft source. Rendering individual magical or portable lights and actual fuel/equipment/spell interactions are **not implemented** here.
- World pause menu offers waiting 1 minute, 10 minutes or 1 hour only when no hostile is nearby. Waiting advances world time, player and NPC condition/action timers and concentration without accelerating animations. Designated beds, short/long rest, racial recharge are Phase 4.

## Verification

Godot 4.5.1 local focused suites: world_phase3_rules_v260_smoke, world_phase3_runtime_v260_smoke, condition_action_v257_smoke, world_combat_v257_smoke, enemy_spawn_smoke, mobile landscape HUD, Android staged boot and post-ready runtime. Rule and runtime suites are also in dual-platform CI. Console cleanup warnings in some headless runs are not evidence of physical device verification. Production signed Android APK/Windows ZIP and updater manifests require independent CI verification after push.

## Deferred and limitations

No weather beyond clear, dynamic magical darkness surfaces, actual spell/torch inventory toggle/fuel, full 3D local grayscale within racial range, full exterior/interior roof map, stealth/hearing/perception-check UI, rest/recharge, NPC race-specific facial visual checks, physics-light all-resolutions profiled Android testing, world-level actor/world transition persistence (only persistent clock data). World tint is intentionally low-cost and may not meet exact grayscale-locality expectations. No changes to source models, rig/bones, materials/textures, original animation clips, or external content PCKs. Preserve existing user data.

## Release gate

Use v0.3.260/code281. Confirm strict CI and both signed official platform releases plus updated manifests and unchanged content packs; test PC night/day and actual Android performance before representing visual quality or full lighting rules as fully validated.
