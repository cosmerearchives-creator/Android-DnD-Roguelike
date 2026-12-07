# World refactor pass 5 — clock and lighting

world.gd reduced from 4,357 to 4268 lines (89 fewer; initial 5,038).

New world_clock_lighting.gd owns the clock instance, save/light update timers, source registry, weather/darkvision visual state and spell-light node/source ID. It implements clock persistence, speed selection, explicit waiting, simulation gates, clock labels, day/night visual lighting, canopy cover, source registration/occlusion, mechanical light/sunlight queries and spell-light synchronization. world.gd keeps compatibility properties (including setters), thin delegates, scene/UI handles and tick orchestration. The existing gameplay_clock.gd/world_illumination.gd rule helpers and storage schema are unchanged.

All 14 extracted helper bodies plus the periodic tick block match the pre-pass source after host qualification and type-inference normalization (body-equivalence.txt). Time/rest timer ordering, visibility rules, ray masks, source ranges, supplied assets and rendering settings are preserved. No gameplay changes or new light effects.

## Validation

- Existing continuation integration passed headless: CONTINUATION_RESULT failures=[] (sibling Continuation/clock-lighting-integration.log).
- Focused actual-hub tests passed headless and NVIDIA: CLOCK_LIGHTING_REFACTOR_RESULT failures=[]. Covers speed/HUD synchronization, active/paused clock and enemy speed, menu gating, owner-specific persistence, explicit wait/action-timer advance without movement, midday/night light, canopy shade, weather sunlight exclusion, darkvision grayscale and ordinary vision, source registration/rejection/occlusion/unregistration, spell-light range/follow/reuse/expiry and cleanup. Logs in sibling Continuation: clock-lighting-focused.log and clock-lighting-focused-gpu.log.
- Godot 4.5.1 editor/import and git diff --check passed.
- Exported full game passed menu -> creator -> hub -> inventory -> eight normal dummy hits -> menu -> saved hub, exit 0 (package.log).

## Delivery and limits

Standard Play Forests of Hell.cmd selects World Refactor Pass 5; previous builds and Playtest Profile preserved. PCK 648012804 bytes; SHA256 361D9E02402774AA0F8DEB0EAD5D4C84239FD92BB9194A03233366E445329D73. Existing compatible Windows EXE reused unchanged.

Existing shutdown ObjectDB/RID/resource warnings and missing compatible test-cleric casting clip remain. Physical Android and exhaustive visual/performance acceptance remain unverified. No commit, GitHub push, updater publication or version change. main HEAD d20db71 and version 0.3.280/build301 unchanged.

Production files: world.gd plus new world_clock_lighting.gd. New focused test: tests/clock_lighting_refactor_smoke.gd/.tscn. Next suggested extraction: rest and recovery lifecycle, preserving rule helpers and current saves. Read docs/world-refactor-handoff.md.
