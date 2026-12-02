# Build 1 character creation candidate — 2026-12-02

Status: TESTED LOCALLY; release not yet verified. Planned version v0.3.263/code284, from v0.3.262/code283 on main.

## Implemented
- Character creator: Race → Appearance → Class → Ability Scores → Proficiencies → Background → Starting Equipment → Review. Previous/Next navigate tabs; only Review offers Create Character.
- Playable level-one class identity: Fighter, Wizard, Cleric (War Domain); class starting HP from existing Hit Dice and racial-adjusted Constitution; class saving throws and skill choices; six Fighter Fighting Styles as selection data, not yet all active combat modifiers.
- Background options Soldier, Sage and Acolyte; class, racial, background skill aggregation, duplicate background skill replacement, background languages where applicable, background tools and starting gold.
- Item-only starting gear alternatives; uses existing inventory item catalog plus data-only Wizard spellbook, component pouch and arcane focus. No asset/model/rig/texture changes.
- Saved class/background/skill/style/selected spells/gear and unique character-generation marker. On first valid new world entry, grants gear once; subsequent continue preserves inventory. Legacy characters with no generation retain legacy save keys. World character sheet reports class/background, uses class saves/HP.
- Wizard/Cleric cantrip and initial Wizard spellbook selection as data. Initial prepared list is bounded by level + spellcasting modifier, including racial-adjusted score. Actual spell preparation interface and spell execution belong to later builds.

## Limitations and known deviations
- Fighter fighting styles, Second Wind and War Priest active combat actions, spell casting/slots/rituals/concentration and Arcane Recovery remain deferred to Builds 2–5; this build does NOT make those mechanics playable. Cleric proficiencies are War Domain only.
- Starting equipment pack alternatives and background gear are a playable 2014-based subset, not a full PHB equipment/economy implementation. Heavy weapons/ranged gear may appear in inventory before full combat firing is implemented. No new models.
- Initial spell choices are recorded but there is no working spellcasting menu in Build 1. The Wizard/Cleric prepared spell list is a provisional default and not a fully user-configurable preparation UI.
- Physical Android touch/UI verification, Windows rendered walkthrough, signed release, GitHub Actions and updater manifests are pending until CI/real devices verify them.

## Tests and safety
- Godot 4.5.1 isolated APPDATA test: BUILD1_CLASSES_CREATOR_INVENTORY_PASS, validating each of three classes, starting gear item IDs, HP/class selection, once-only grant, cross-owner rejection, class/equipment tabs and Next/Previous/Review navigation. Run on PC and mobile-simulated startup modes.
- Regression passes observed: CHARACTER_RUNTIME_V256_OK, CHARACTER_RULES_V256_OK, REST_WORLD_V261_SMOKE_PASS, STEALTH_WORLD_V262_PASS, inventory tabs. Historical Godot dummy renderer shutdown warning is not a script error.
- Earlier class tests in this session mistakenly overwrote the *local Windows Godot development user's* hero.cfg and inventory_v1.json through user://. The current mutated files were copied to .build1-private-save-backup, and historic v221/v223–v225 backups were found but are incomplete profiles and do not prove the exact prior state. Do not claim restoration. All remaining Build 1 tests run under isolated APPDATA/LOCALAPPDATA. The user's phone/actual downloaded game saves were not accessed through Desktop Commander.
- Unrelated local project.godot, front_menu.tscn and untracked texture/model assets excluded from staging; original skeletons and textures unchanged.
- Earlier experimental world class/spell code removed from Build 1; a local-only patch is kept at docs/build1-unpublished-world-experimental.patch for future phased integration.

Next build: Fighter six Fighting Styles and Second Wind, with combat and rest tests. Then shared spellcasting, Wizard and War Cleric in approved order.