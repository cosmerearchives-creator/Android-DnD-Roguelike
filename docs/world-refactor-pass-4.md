# World refactor pass 4 — scenery streaming

world.gd reduced from 4,503 to 4357 lines (146 fewer; initial 5,038).

New world_scenery_stream.gd owns the deterministic placement plan, source-scene cache, scene root, resident chunks, requests, progress counters, bounded instantiation, distance visibility and existing landmark compatibility hooks. It owns the actual state, not just copied functions. world.gd retains read-only compatibility accessors, thin method delegates and the startup/tick coordinator. Canonical chunk/budget constants live in the module and world exposes aliases for current consumers.

All six extracted method bodies and forest-plan construction match the previous source after only host qualification/type-inference normalization (body-equivalence.txt). RNG draw order, 419 actual placements, source assets/transforms, collision, 24m chunk mapping, load/unload radii and PC/mobile instantiation budgets are unchanged. No model/rig/material/texture or grass change.

## Validation

- Existing continuation integration passed headless: CONTINUATION_RESULT failures=[] (sibling Continuation/scenery-refactor-integration.log).
- New actual forest streaming test passed headless and NVIDIA: SCENERY_STREAM_REFACTOR_RESULT failures=[]. Checks desktop startup gate/cache release, placement ownership, bounded per-call loading, far chunk geometry/collision deletion, exact transform restoration on returning, unchanged plan, no duplicate queueing, mobile active/retained radii, mobile draw distance and negative-coordinate chunk mapping. streaming-headless.log, streaming-graphics.log and startup.log. Initial fixture picked a chunk outside the authored placement area; corrected to populated interior chunk (-80,-80), with no production behavior change.
- Seven extracted bodies/blocks compared equal to pre-pass source.
- Godot 4.5.1 editor/import and git diff --check passed.
- Exported full-game package passed menu -> creator -> hub -> inventory -> eight normal dummy hits -> menu -> saved hub, exit 0 (package.log).

## Delivery

Standard Play Forests of Hell.cmd selects World Refactor Pass 4. Existing Playtest Profile and older packages remain. PCK 648009404 bytes; SHA256 E50E90D92CD6F30237E4FAAE3F167946EDDE782FCA15284B8D5C3632FF470A28. Existing compatible EXE reused unchanged.

Physical Android performance/thermal and exhaustive manual forest review remain unverified. Existing shutdown ObjectDB/RID/resource warnings and the missing compatible test-cleric casting clip remain. No GitHub changes, commit/push/updater release/version bump. main HEAD d20db71; version 0.3.280/build301 unchanged.

Next focused extraction: world clock and lighting lifecycle. Continue preserving behavior and run the relevant existing rule/integration tests. Read docs/world-refactor-handoff.md.
