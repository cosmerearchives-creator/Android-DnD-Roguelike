# v0.3.243 — 2014 weapon statistics, rarities, landscape menu and damage feedback

## Implementation
- Landscape Android main menu reuses existing `res://menu_landscape.png` and reduced landscape-height controls. Original PNG unchanged; fullscreen crop follows aspect.
- `godot/weapon_stats.gd`: all 37 catalogued PHB 2014 simple/martial weapon families with damage, damage type, special properties, gold cost, 2014 reach/ranges, and versatile dice. Class starting proficiency maps and specifically supported subrace/race weapon training. No 2024 weapon mastery or custom secondary abilities.
- Real melee damage from equipped weapon dice and additive +1/+2/+3 attack/damage bonus. Player combat uses actual saved Strength and a provisional Dexterity 10 and Fighter proficiency until playable class/ability selection is implemented; enemies use Bandit STR 11 / DEX 12, proficiency +2. Existing turnless 1-second player and 1.5-second enemy cooldowns stay unchanged. Melee reach is recognized; standard two-handed equipment must leave the off hand free.
- Enemies choose a 3D variant independently of enhancement (normal 75%, +1 20%, +2 4%, +3 1%). Their combat profile, weapon mesh visual, corpse loot, item stack, saved item, equipped variant, and re-equipped player 3D model all retain the enhancement. Existing inventory JSON lacking new fields loads as normal (+0) equipment.
- Per-instance additive emissive material overlay, with no modifications to GLB source bytes, original surface textures, texture compression, rigs, imported clips, models, bone maps, or weapon fitting presets. +1 green, +2 blue, +3 yellow.
- Attack source location is now passed from enemy AI to player and converted to camera-relative screen-space; red edge shader fades ~0.42 seconds. New short synthesized placeholder impact sound plays on actual HP loss. No new downloadable sound pack or imported audio asset. A final user-chosen SFX file is left for the PC-side pass.

## Not in this update
- Death animations for humanoids and creatures: separate PC-side work, deliberately untouched.
- Choice of finished hit SFX file: separate PC-side work; generated placeholder is audible now.
- 2024/5.5e weapon mastery and secondary weapon abilities.
- Actual character class/ability-score creator, non-Fighter proficiencies until saved class exists, feats, special creature proficiency.
- Heavy-weapon Small creature disadvantage, full two-weapon combat, net special effects, lance special effects, ammunition/projectile/reloading mechanics; these rules are represented in data or deferred, **not claimed functional**.
- Armor/shield enhancement drop generation, magic armor AC calculations, permanent light sources; enemy randomization applies to hostile humanoid melee weapons only.

## Acceptance
- `godot/tests/weapon_enhancements_v243_smoke.gd` validates all 37 weapon entries, damage and crit, proficiency, 75/20/4/1 seeded distribution, stack differences, opt-in disposable-profile persistence and save restoration, and directional feedback.
- Existing melee player weapon, NPC corpse loot, enemy spawn, combat, inventory, and landscape-HUD tests must continue passing.
- Mandatory build gate: all six Android and all six Windows PCKs must reuse SHA/size-verified original pack references (`v0.3.227/v0.3.228`) from published `v0.3.242`, not regenerate ~2.06 GB.
- Before announcing public publication: verify signed APK and Windows ZIP, exact tag/commit, publicly served manifest references and checksum matches, and complete CI.
- Physical phone after installation: screen menu image and controls, actual red flash direction, hit audio volume, weapon aura appearance/FPS, update installs without deleting saves or redownloading packs.
