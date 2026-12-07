# World refactor pass 7 — inventory and equipment integration

world.gd reduced from 4,148 to 3894 lines (254 fewer; initial 5,038).

New world_inventory_equipment.gd owns inventory/loot panel state and HUD restoration state, cached armor/speed values and base equipment scores. It implements equipment stat/visual callbacks, one-time Gnome staff provisioning, inventory/action-panel connection, desktop/mobile corpse transfers, armor calculations and character-sheet assembly. Existing inventory data/rule/UI helpers and save formats remain unchanged. world.gd retains compatibility properties/setters and thin delegates; combat state and tick ordering stay in world.

All 11 extracted methods match the actual pre-pass source after only world qualification and dynamic type-inference normalization (body-equivalence.txt). No new gear, stats, visuals, loot rules, save migration behavior or gameplay changes. The initial generation attempt captured adjacent global declarations after the equipment method; corrected the extraction boundary before validation, retaining those fields in world. Diagnostic failed-attempt logs remain in local QA.

## Validation

- Existing continuation integration passed headless: CONTINUATION_RESULT failures=[] (sibling Continuation/inventory-refactor-integration2.log). Covers action selection, saved digit/numpad assignments and other gameplay.
- Focused actual-hub checks passed headless and NVIDIA: INVENTORY_EQUIPMENT_REFACTOR_RESULT failures=[]. Covers scale armor/shield AC synchronization, chain-mail Strength speed penalty, robe Wisdom bonus and base-score restoration, no refill of spent class uses, equipment persistence, unchanged generic-equipped character meshes/rig, one inventory owner, pause/tab reuse/close/HUD restoration, character-sheet stats, action-selection signals and exactly-once desktop/mobile loot paths including cancel/claim cleanup. Loot uses a catalog-backed corpse fixture through the existing enemy claim API; it is not a new enemy spawning feature. Logs in sibling Continuation: inventory-equipment-focused.log and inventory-equipment-focused-gpu.log.
- Godot 4.5.1 editor/import and git diff --check passed.
- New full-game package passed menu -> creator -> hub -> inventory -> dummy attacks -> menu -> saved hub for both Shifter and Gnome, exit 0 (package-shifter.log, package-gnome.log). The Gnome check verifies original staff ownership/equipping, derived 58-bone avatar and inventory portrait; Shifter uses its 28-bone original.

## Delivery and limitations

Standard Play Forests of Hell.cmd selects World Refactor Pass 7; Playtest Profile and earlier packages preserved. PCK 648020732 bytes; SHA256 67B0FC25CA432DB02DB99401E88EC03FE9215294A84388F27535A80CCC0EEE2E. Existing compatible EXE reused unchanged.

Existing shutdown ObjectDB/RID/resource warnings and missing compatible test-cleric casting clip remain. Physical Android and exhaustive manual equipment/UI appearance/performance acceptance remain unverified. No GitHub changes, commit/push/updater release or public version change. main HEAD d20db71; version 0.3.280/build301 unchanged.

Production changes: world.gd plus new world_inventory_equipment.gd. New focused fixture tests/inventory_equipment_refactor_smoke.gd/.tscn. Next suggested extraction: general and racial ability menu/dispatch. Continue one responsibility per pass; see docs/world-refactor-handoff.md.
