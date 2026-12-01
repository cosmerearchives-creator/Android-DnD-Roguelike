# Level 1 Racial Systems — approved 2026-12-01

**Authority:** Accepted user planning conversation, using 2014 D&D 5e and the agreed original 2016 Volo's Guide, 2018 Mordenkainen's Tome of Foes, and 2019 Eberron rules. These are APPROVED DESIGN decisions, not proof of in-game implementation. Gameplay uses both monster-stat-block enemies and character-based NPCs with player-like racial traits/class/level; race, class, faction, and hostility are independent. No unique race meshes/rigs required for stats.

## Accepted race traits, one by one

| Race or subrace | Accepted level-1 features |
| --- | --- |
| Half-Orc | 60-ft Darkvision; Menacing (Intimidation); Relentless Endurance (1 HP instead of zero, once/long rest unless outright death); Savage Attacks (one extra melee weapon damage die on critical) |
| High Elf | Elf Darkvision/Fey Ancestry/Keen Senses (Perception)/Trance (4-h rest); Elf Weapon Training; chosen Wizard cantrip using INT; additional chosen language |
| Wood Elf | Elf shared traits and Elf Weapon Training; Fleet of Foot (35-ft walk); Mask of the Wild |
| Drow | Elf shared traits; Superior Darkvision (120 ft.); Sunlight Sensitivity; Dancing Lights at level 1; Drow Weapon Training |
| Sea Elf | Elf shared traits; spear/trident/light crossbow/net training; Child of the Sea (30-ft swim, breathe air/water); Friend of the Sea; Aquan |
| Eladrin | Elf shared traits; Fey Step 30-ft visible destination, bonus action, short/long rest recharge (seasonal bonuses later) |
| Shadar-kai | Elf shared traits; necrotic resistance; Blessing of the Raven Queen 30-ft teleport bonus action, long rest recharge (level-3 bonus later) |
| Half-Elf | Darkvision, Fey Ancestry, two skills of choice; chosen additional language |
| Orc | Darkvision, Menacing, Powerful Build, Aggressive charge (6-second bonus action cooldown in real time; no extra attack) |
| Goblin | Darkvision; Fury of the Small (+level damage to larger target once short/long rest); Nimble Escape (Hide/Disengage bonus action) |
| Hobgoblin | Darkvision; Martial Training (light armor +two chosen martial weapons); Saving Face (+1 per visible nearby ally, max +5, once short/long rest) |
| Bugbear | Darkvision, Powerful Build, Long-Limbed (+5-ft reach on own turn), Sneaky (Stealth), Surprise Attack (+2d6 on qualifying first turn) |
| Firbolg | Powerful Build; Hidden Step (temporary invisibility); Detect Magic and Disguise Self racial casting; Speech of Beast and Leaf |
| Goliath | Powerful Build, Natural Athlete (Athletics), Stone's Endurance (reaction 1d12+CON damage reduction), Mountain Born (cold resistance, high-altitude adaptation) |
| Tiefling | Darkvision, Hellish Resistance (fire), Infernal Legacy (Thaumaturgy; later spells deferred) |
| Aasimar | Darkvision, Celestial Resistance (radiant/necrotic), Healing Hands (level HP once long rest), Light Bearer (Light cantrip) |
| Githyanki | Decadent Mastery (one skill OR tool, one language), Martial Prodigy (light/medium armor + shortsword/longsword/greatsword), invisible Mage Hand (INT); later spells deferred |
| Githzerai | Mental Discipline (advantage vs charm/fear), invisible Mage Hand (WIS); later spells deferred |
| Dwarf (shared) | Darkvision, Dwarven Resilience (poison damage/save), Dwarven Combat Training, chosen Smith/Brewer/Mason tools, Stonecunning, 25-ft walk ignoring heavy armor Strength speed penalty |
| Hill Dwarf | Shared Dwarf + Dwarven Toughness (+1 max HP per level) |
| Mountain Dwarf | Shared Dwarf + light and medium armor proficiency |
| Gnome (shared) | Darkvision, Small, 25-ft walk, Gnome Cunning (advantage on INT/WIS/CHA saves against magic) |
| Forest Gnome | Minor Illusion (INT); Speak with Small Beasts |
| Rock Gnome | Artificer's Lore; Tinker's Tools; Tinker (toy, fire starter, music box) |
| Deep Gnome | Superior Darkvision (120 ft.), Stone Camouflage (Stealth advantage in rocky terrain) |
| Halfling (shared) | Lucky (reroll d20 natural 1), Brave (fear saves), Halfling Nimbleness, Small, 25-ft walk |
| Lightfoot Halfling | Naturally Stealthy (hide behind larger creature) |
| Stout Halfling | Stout Resilience (poison damage resistance and save advantage) |
| Shifter (shared) | Darkvision; Shifting (bonus action, one minute, temporary HP level+CON minimum 1, short/long rest recharge) |
| Beasthide | Shift +1d6 temporary HP, +1 AC; always Athletics proficiency |
| Longtooth | Shift bonus-action 1d6+STR bite; always Intimidation proficiency |
| Swiftstride | Shift +10-ft speed, reaction move 10 ft when adjacent enemy ends its turn; always Acrobatics proficiency; base 35-ft speed |
| Wildhunt | Shift Wisdom check advantage and block nearby enemies' attack advantage unless incapacitated; always Survival proficiency |
| Standard Human | +1 to all six abilities; Common and chosen language |
| Variant Human | +1 to two chosen different abilities; chosen skill, feat and language. Choice UI/feat implementation pending |

All approved **fixed racial ability score increases**, with choice-dependent increases where the 2014-era rules require them; no global freely assigned stat bonuses. Normal weapon/armor/skill/tool proficiency and 1/5/9/13/17 proficiency progression; no stacking. Monster-stat-block Goblins etc. do NOT gain character levels or player trait overrides unless explicitly spawned as character-based NPCs.

## Accepted shared mechanics

Darkvision and Superior Darkvision use 60-/120-ft ranges, low-light reinterpretation, grayscale darkness, magical darkness exclusion. Drow Sunlight Sensitivity checks direct sunlight on attacker OR target, with shade protections. Resistances use damage-type-specific halving, not invulnerability. Trance requires actual rest and world-clock machinery. Automatic abilities should reuse shared damage, skill, stealth, saves, casting and rest frameworks.

Racial ability HUD: single button for one ability, expandable selection for multiple; passives have no button; spent abilities grayed out, timers and optional auto-use toggles visible. Racial spells share spellcasting UI when available. Real-time action economy: weapon/action-specific attack speed; shared 6-second bonus action cooldown; independent shared 6-second reaction cooldown; continuous movement. Actual short-/long-rest recharge remains separately enforced.

## Accepted ten-phase development order

1. Racial stats, ability score bonuses, movement, size, proficiencies.
2. Damage resistance, saving throws, advantage/disadvantage.
3. World clock, lighting, Darkvision, shade.
4. Short/long rests, Trance and ability recharge.
5. Combat-related racial abilities.
6. Stealth, Perception and detection.
7. Racial ability HUD/controls.
8. Racial spells and cantrips.
9. Environmental, crafting, language/dialogue, aquatic and animal interaction abilities.
10. Player-like NPC stats/class/level integration alongside standard monsters, comprehensive verification.

**v0.3.255 Phase-1 candidate:** `godot/racial_rules.gd` contains all valid current catalog race/subrace modifiers, size, speed, proficiencies, pending choices and trait IDs. Player walking uses racial speed loaded from hero.cfg; weapon proficiency uses the common rules profile; creator shows a read-only race-rules summary; hostile adventurers retain a racial profile for later character-sheet integration. No finished ability-score editor, selected proficiency controls, real racial HP/attack stats, class leveling, trait activation or monster-derived combat is claimed. Existing bandit-style enemy test stats remain until phase 10. Standard Human is the current selectable appearance profile; Variant Human and Aasimar subtype-specific ability modifiers await a proper creator selection workflow. Raw source assets/bone maps/animations/textures unchanged.

**Validation gates:** headless Godot parsing plus focused and existing smokes, human/monster separation, PC/Android startup/render regression, preserved user save, build/version/upload, release artifact and update manifest verification, real-device visuals and phone performance separately. Source present != tested != published.
