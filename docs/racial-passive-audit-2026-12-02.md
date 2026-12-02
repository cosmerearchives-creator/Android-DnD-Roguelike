# Level-one racial feature implementation audit — 2026-12-02

**Scope:** Read-only review of the actual Godot source at `main` commit `bbe7f2beb998c862bbeea86db6ea04f9ccf28782` (v0.3.261/code282), approved racial roster and v0.3.255–261 tests. No gameplay or assets changed. Review done on Stormfather; `git ls-remote origin refs/heads/main` matched the local commit at review time. Consequently the user's separately reported Phase 5 publication is **not visible on this remote branch** and its implementation cannot be audited here. This document must be refreshed when that commit is available.

**Status definitions:** **Connected** = a live gameplay caller was found (not a hardware validation claim); **Partial** = a data definition or helper exists but some approved behavior is absent; **Catalog only** = trait is listed without a gameplay implementation; **Deferred** = deliberately dependent on an upcoming interaction/casting/level system. These are evidence-qualified source statuses, not assertions of full device functionality. Four existing Godot headless smoke scripts exited 0: `racial_phase1_smoke.gd`, `character_rules_v256_smoke.gd`, `condition_action_v257_smoke.gd` and `world_phase3_rules_v260_smoke.gd`. No new gameplay tests, APK, PC ZIP or physical phone tests were performed.

## Already connected — do NOT rebuild

- **Ability score increases, subrace merge, size, speed and racial skill/tool/weapon/armor choice data:** `racial_rules.gd`, `character_profile.gd` and creator; live weapon/armor and speed integrations are present. The class/level and some choice-specific systems remain incomplete. Weapon/armor proficiency and skill choice data must not be mistaken for full class functionality.
- **Darkvision / Superior Darkvision:** `world_illumination.gd` resolves 60/120 ft using inherited trait profile and light classification. **Drow Sunlight Sensitivity:** `world.gd` / `enemy_spawner.gd` apply sunlight attack disadvantage. **Fleet of Foot / Swiftstride base speed:** profile speed feeds world movement. **Dwarven armor movement:** `armor_rules.gd` / `world.gd` heavy-armor speed exception is connected.
- **Resistances:** `character_rules.gd` applies Tiefling fire, Aasimar radiant+necrotic, Shadar-kai necrotic, Dwarf poison and Stout poison in combat damage paths. Goliath cold is also applied; see rules-source concern below.
- **Fey Ancestry:** `condition_rules.gd` includes advantage against charm-tagged saves and magical-sleep immunity for Elf (including High, Wood, Drow, Eladrin, Shadar-kai, **Sea Elf**) and Half-Elf; `world.gd` calls immunity protection before applying player conditions. Repeat-save paths use racial save modifiers. Source-connected, but not proof every initial magical effect sends correct tags or calls a saving throw.
- **Dwarven Resilience, Stout Resilience, Halfling Brave, Gnome Cunning, Githzerai Mental Discipline:** racial save-advantage rules exist and player/enemy repeated-save callers use them; damage resistance connected where relevant. **Partial overall** until all initial saving throw/check callers feed effect tags consistently.
- **Halfling Lucky:** automatic natural-one reroll is used by player/enemy attack rolls and repeat condition saves. **Partial** because not all ability checks, contested checks and other d20 save paths use it. It should not be represented as universal.
- **Elven Trance:** `rest_rules.gd` / `world.gd` connect four-hour recovery for eligible Elf subraces. **Hill Dwarf Dwarven Toughness:** `character_profile.gd` adds 1 HP at level one; per-level progression awaits leveling.
- **Menacing / Keen Senses / Sneaky / Natural Athlete / Skill Versatility / Decadent Mastery / Martial Training / weapon training:** racial proficiency data feeds appropriate creator/skill/weapon/armor code, though future noncombat checks and all dependent choices remain to be audited separately.

## Catalog-only or incompletely integrated — avoid duplicating the trait database

| Race/subrace | Trait | Source assessment and needed gameplay connection |
| --- | --- | --- |
| Half-Orc | Relentless Endurance | Catalog only; no drop-to-1-HP / once-per-long-rest damage intercept identified |
| Half-Orc | Savage Attacks | Catalog only; critical melee weapon dice use standard double-dice logic, not extra racial die |
| Bugbear | Long-Limbed | Catalog only; no +5-ft own-turn reach connection |
| Bugbear | Surprise Attack | Catalog only; no qualifying first-turn +2d6 rule |
| Orc / Bugbear / Firbolg / Goliath | Powerful Build | Catalog only; no size-step carrying, pushing, dragging or lifting calculation |
| Goblin | Fury of the Small | Catalog only; no larger-target bonus damage or resource expenditure |
| Goblin | Nimble Escape | Catalog only; no racial bonus-action Hide/Disengage activation |
| Hobgoblin | Saving Face | Catalog only; no nearby-visible-ally save/check modifier or recharge |
| Goliath | Stone's Endurance | Catalog only; no reaction damage-reduction roll/recharge |
| Halfling | Halfling Nimbleness | Catalog only; no move-through-larger-creatures collision rule |
| Wood Elf | Mask of the Wild | Catalog only; no special natural-obscurement Hide eligibility |
| Lightfoot Halfling | Naturally Stealthy | Catalog only; no hide-behind-larger-creature eligibility |
| Deep Gnome | Stone Camouflage | Catalog only; no rocky-terrain Stealth advantage |
| Dwarf | Stonecunning | Catalog only; no eligible stonework History checks and doubled proficiency |
| Rock Gnome | Artificer's Lore | Catalog only; no specialized History double-proficiency checks |
| Sea Elf | Child of the Sea | Catalog only; no swimming speed / air-and-water breathing rule |
| Sea Elf / Firbolg / Forest Gnome | Friend of the Sea / Speech of Beast and Leaf / Speak with Small Beasts | Catalog only; future creature communication/dialogue interactions |
| Goliath | Mountain Born | Cold **damage resistance** is connected through `RACIAL_RESISTANCES`; high-altitude/cold-climate adaptation is not. Confirm approved departure from original older Goliath rules before changing |
| Dwarf | Dwarven Toughness | +1 level-one HP connected; future level-up HP gain missing |
| Halfling | Lucky | Attack/repeat-save callers connected; generic checks, contested checks and other saves need shared integration |
| Elf / Half-Elf, Dwarf, Halfling, Gnome, Githzerai | Fey Ancestry / resilience / Brave / Gnome Cunning / Mental Discipline | Condition predicates connected; initial effect save and tag routing not comprehensively connected/verified |
| Githyanki | Decadent Mastery | Choice metadata and creator support present; skill/tool check systems must consume selections |
| Human | Variant Human | Explicit unselectable `VARIANT_HUMAN` option; feat/variant selection not available |
| Shifter (four subraces) | Shifting and subrace effects | Traits registered; temporary HP, AC, attack, movement, reaction and Wildhunt effects not operational |
| Firbolg | Hidden Step | Registered; temporary invisibility + recharge integration not connected |
| Eladrin / Shadar-kai | Fey Step / Blessing of Raven Queen | Registered; teleport controls, action use and recharge not connected |
| Aasimar | Healing Hands / Light Bearer | Registered; heal ability and Light cantrip not connected |
| High Elf, Drow, Tiefling, Githyanki, Githzerai, Forest Gnome | Racial cantrips/psionics/spells | Registered; casting/spell interfaces deferred |
| Rock Gnome | Tinker | Registered; creation/inventory interaction deferred |

**Important cross-system limitations:** The present `enemy_spawner.gd` assigns random racial appearance, speed, size, resistance, senses and a subset of roll modifiers to character-based hostiles, but its main combat stats remain a Bandit/test stat block. Do not claim race-derived full NPC stats or all passive traits until later NPC integration. The general character sheet presents catalog trait IDs but does not establish that every listed effect fires in gameplay. The `condition_rules.gd` save advantage expects tags such as `charm`, `fear`, `poison`, `magic`; mismatched/absent tags silently defeat those features. `world.gd` applies initial conditions directly after immunity checks; an initial save is not universally rolled in that entry point.

## Recommended scope — next approved work, NOT implemented by this audit

1. **Keep and regression-test** existing shared save, immunity, resistance, speed, vision, Trance and proficiencies; avoid rebuilding their data.
2. Implement **missing combat passives only** in a shared damage/action pipeline: Relentless Endurance, Savage Attacks, Long-Limbed, Surprise Attack, Fury of the Small, Stone's Endurance, Saving Face, and universal Halfling Lucky coverage. Preserve separate action/bonus/reaction and six-second real-time speed settings.
3. Implement **remaining movement/stealth/carry rules** when the corresponding actual detection/movement systems are verified: Powerful Build, Halfling Nimbleness, Mask of the Wild, Naturally Stealthy, Stone Camouflage, Sea Elf swim/breathing.
4. Add source tags and initial-save coverage for charm/fear/poison/magic; tests must prove first application and repeated saves for player and hostile, including Sea Elf Fey Ancestry. Ensure racial trait gating works with approved 2014-era sources.
5. Leave **activated racial spells, teleport, Shifting, crafting and animal speech** for their already-approved dependent phases; integrate by reuse, not duplicate feature registries.
6. Reconcile Phase 5 code/release visibility before any stealth-related implementation. At this audit `origin/main` was `bbe7f2b`, v0.3.261, with no Phase 5 changes visible.

**No new skeleton, bone map, animation or texture is needed for this source/documentation audit.** No source assets were read or modified. Do not upgrade any item above to “device-verified” from this evidence alone.
