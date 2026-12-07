# World refactor pass 6 — rest and recovery

world.gd reduced from 4,268 to 4148 lines (120 fewer; initial 5,038).

New world_rest_recovery.gd owns rest state, menu/control references, short-rest/preparation compatibility state, persistence, safety gates, short/long rest/Trance lifecycle, hit dice, supplies, Arcane Recovery, resource registration/spending and survival-exhaustion application. Existing rest_rules.gd/class_spellcasting.gd helpers remain unchanged. world.gd retains compatibility properties/setters and thin delegates; other modules read the same rest dictionary through those properties. No new rest rule, save schema, preparation restriction, asset or UI design.

All 15 extracted method bodies match the pre-pass source after only world-context qualification and type-inference normalization (body-equivalence.txt). Existing durations, RNG use, recharge ordering, healing bounds, supply accounting and clock/combat save calls are preserved.

## Validation

- Continuation integration passed headless, CONTINUATION_RESULT failures=[] (sibling Continuation/rest-refactor-integration.log).
- Focused actual-hub rest checks passed headless and NVIDIA, REST_RECOVERY_REFACTOR_RESULT failures=[]. Covers single state/UI owner; danger/0 HP/incapacity gates; one-hour short rest, hit-die healing and no double spending; short-only versus long resource recharge; ration/waterskin consumption and empty-container handling; bedroll requirement; eight-hour long rest, HP/hit-die/daily resource/exhaustion recovery; daily restriction; Human rejection and Elf four-hour Trance; Wizard Arcane Recovery and daily limit; persisted mana/rest state; automatic spell availability retained. Logs in sibling Continuation: rest-recovery-focused.log and rest-recovery-focused-gpu.log.
- Godot 4.5.1 editor/import and git diff --check passed.
- Exported full-game package passed menu -> creator -> hub -> inventory -> eight normal dummy hits -> menu -> saved hub, exit 0 (package.log).

## Delivery and limitations

Standard Play Forests of Hell.cmd selects World Refactor Pass 6, preserving Playtest Profile and earlier builds. PCK 648016264 bytes; SHA256 E30D7EF4CEB1AC77D6D195A6F1DCA152EBEB5955E29C6F31E40C73EFB17022CB. Existing compatible EXE reused unchanged.

Existing shutdown ObjectDB/RID/resource warnings and missing compatible test-cleric casting clip remain. Physical Android and exhaustive manual UI/performance acceptance remain unverified. No commit, GitHub push, updater release or version bump. main HEAD d20db71; version 0.3.280/build301 unchanged.

Production changes are world.gd and new world_rest_recovery.gd. New test fixture tests/rest_recovery_refactor_smoke.gd/.tscn. Next suggested extraction: inventory and equipment integration. Continue one focused responsibility per pass; see docs/world-refactor-handoff.md.
