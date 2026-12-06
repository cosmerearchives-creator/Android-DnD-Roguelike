# Unpublished class implementation candidate — 2026-12-02

Status: INCOMPLETE / NOT COMMITTED / NOT PUBLISHED. Verified main remains commit `be9c065`, version `0.3.262`, Android versionCode `283`.

## User authorization and scope
Publishing mode requested for level-one Fighter, Wizard, and War Cleric; Soldier/Sage/Acolyte backgrounds; approved class skill choices and starting equipment; selected nine Wizard cantrips, six Cleric cantrips, sixteen Wizard first-level spells, thirteen Cleric first-level spells; rest and class/spellcasting UI. This authorizes development but does not authorize silently dropping approved functionality.

## Work performed locally
Modified (NOT committed): `godot/character_profile.gd`, `godot/creator_workshop.gd`, `godot/armor_rules.gd`, `godot/weapon_stats.gd`, `godot/world.gd`. New untracked `godot/level_one_spells.gd` and `godot/tests/level_one_classes_v263_smoke.gd`. A number of one-off `scripts/*v263.py` files are also untracked. Existing unrelated local edits to `godot/front_menu.tscn`, `godot/project.godot` and other assets have NOT been included, altered, staged or committed in this pass.

Candidate creator has a Class tab with Fighter fighting style and Wizard/Cleric cantrip selection, Wizard spellbook selection, a Background tab and save fields for class/background/class skills. Candidate runtime has Second Wind, War Priest, class resource slots, basic spell-menu hooks and a small subset of experimental spell effects. It is not the fully approved system.

## Blockers — do not publish as complete
1. All six Fighting Styles are not operational; Archer ranged weapon attacks remain unsupported, and Great Weapon Fighting, Protection, and Two-Weapon Fighting are not connected.
2. Many approved spells are catalog-only or disabled. Spell attack/save/AoE/targeting, magical status effects, concentration, timing and rituals are incomplete or inaccurate. Magic Missile can fail on natural 1; Guiding Bolt's advantage, Ray of Frost's slowing effect, other spell effects are absent. Some spells appear enabled but don't perform their full 2014 effects.
3. Wizard and Cleric spells are over-prepared in creator; spell preparation after a long rest isn't implemented. Arcane Recovery daily use/recharge isn't operational.
4. Starting equipment selection and inventory grants for Fighter, Wizard and War Cleric aren't connected; old Fighter test inventory is still default. Background duplicate skill replacement and several proficiencies are incomplete.
5. New targeted `level_one_classes_v263_smoke.gd` did not complete, was stopped; test also needs isolated user save paths before rerun. Do not count this as a pass.
6. Physical Android/Windows gameplay, signed export, release manifests and updater have NOT been tested/verified for this candidate. GitHub workflows NOT triggered.
7. Existing immediate death at 0 HP makes Spare the Dying inapplicable until future death-save implementation, per prior plan.

## Tests observed
- `res://tests/character_runtime_v256_smoke.gd`: exit 0 and `CHARACTER_RUNTIME_V256_OK` earlier, prior to all last runtime edits.
- `res://tests/rest_world_v261_smoke.gd`: exit 0 and `REST_WORLD_V261_SMOKE_PASS` after last source repair, with known dummy renderer shutdown warnings.
- Godot world script parse incident: an attempted whitespace cleanup converted newlines into literal backslash-n strings; subsequently restored physical line endings. Final rest/world smoke test passed after repair. The prior `character_rules_v256_smoke.gd` printed a pass marker and exit 0 even while reporting a SCRIPT ERROR, so it must NOT be considered a valid pass.
- `git diff --check` for the modified intended files returned no errors, aside from LF/CRLF warning.

## Mandatory next steps
Review AGENTS.md and current repository documentation; repair and validate the candidate or roll back only the uncommitted files listed above to avoid accidental publication. Fix all blockers, add isolated reliable Godot tests including real creator completion and save/restart, class action mechanics, full approved spell roster, class-based gear and Android/Windows parity; run local smoke and regressions. Update permanent docs and version, commit only authorized source/docs, push to main, verify both builds, release assets and updater manifests. No skeletons, bone maps, animations, textures or downloaded models were edited in this pass.

No publication claim is justified by this work.
