# v0.3.273 — Medium/Heavy Armor and Wisdom Robe Placeholder Integration

Date: 2026-12-03. Publishing-mode gameplay update on `main` for Android and Windows. VersionName `0.3.273`, versionCode `294`.

## Authorized scope and acceptance

Continue the already completed v0.3.271 lightweight Leather Armor and mobile combat-testing zone. Add a **medium armor placeholder**, a **heavy armor placeholder**, and a **robe with +2 to the spellcasting ability score that War Clerics use**. The source confirms Cleric's 2014 5e casting ability is **Wisdom**. Therefore, the custom Robe of Wisdom grants **+2 WIS score while equipped**, rather than +2 directly to the WIS modifier. For example, WIS 14 → WIS 16 changes the modifier +2 → +3, improving spell attack and spell save DC by **+1**. This is a CUSTOM item; no claim that the robe is 2014 PHB equipment.

## Visual/equipment changes

- **Chain Shirt** (`chain_shirt`), 2014 medium armor: AC **13 + Dexterity modifier (maximum +2)**. Existing equipment catalog ID and armor rules are reused, with a new eight-piece rigid iron/chain-style placeholder: torso, neck trim, belt, left/right shoulder guards and cuffs, plus front chain overlay.
- **Chain Mail** (`chain_mail`), 2014 heavy armor: **AC 16**, no Dexterity AC bonus; Strength 13 minimum to avoid the 10-ft movement penalty and Stealth disadvantage remain in existing armor rules. Ten-piece heavier gray steel placeholder: torso, neck, belt, four limb guards, two hip faulds and front breast plate.
- **Robe of Wisdom** (`robe_of_wisdom`), new magical test item in the **Body** equipment slot, weight 4 lb. Ten-piece purple/gold rigid fabric silhouette including two split hip skirt segments; stays classified as unarmored for AC and 2014 spellcasting requirements. No armor proficiency requirement. Provides **+2 to effective Wisdom score** for the wearer while equipped. Item text explicitly says it is custom. Mage Armor remains compatible with an unarmored robe.
- Leather Armor remains unchanged and reuses its existing seven-piece placeholder when the existing 28-bone avatar is equipped with it.
- `player_equipment_visual.gd` exposes `apply_item(model,item_id)` and preserves its old `apply(model,bool)` wrapper, so wardrobe and legacy callers remain compatible. Inventory portrait and in-world player model both show the actually equipped Body item; switching hides the former outfit with no duplicate bone attachments.
- The lightweight arena pause menu now offers visual-only preview buttons for Leather, Chain Shirt, Chain Mail and Wisdom Robe. Visual previews **never** change AC, hero attributes, inventory or spells. The explicit **Add armor and robe samples to inventory** button grants any missing test items once each, so real inventory equipping can be tested; this intended user action persists normally. The three existing arena humanoids display Leather/Chain Shirt/Chain Mail cosmetic samples; their preexisting enemy creature AC and loot rules do not change.
- The character sheet/inventory stats refresh immediately on equip or unequip, including the temporary WIS score.

## Ability effects and persistence

- A new pure equipment effect `equipment_ability_effects.gd` calculates effective WIS by copying the canonical base scores. The original rolled/assigned/racial ability scores in `hero.cfg` are never overwritten by the robe.
- In-world casting code uses the same effective `player_character.scores` for attack bonuses, saving-throw DCs, preparation limits, healing effects, ability checks/saves and War Priest uses. For War Priest, equipping updates the maximum without refilling previously spent uses; removing the robe clamps to the valid maximum.
- Reequipping does not stack the modifier; unequipping restores the original score. The same item can improve WIS saves/checks for a non-Cleric wearing it, but only a Wisdom-based caster (currently Cleric) derives higher spellcasting from that WIS score. Wizard INT casting is unaffected.
- No original skeleton, supplied bone map, character GLB, authored animation, source texture/PBR, MP3 or import-quality settings were changed. All original bone maps stay complete. Godot creates only low-poly BoxMesh/CylinderMesh pieces with basic materials, attached directly to original validated `mixamorig` bones (28/66/82 counts) without inventing or modifying rigs or skin weights.
- Existing content-pack SHA reuse is enforced for `v0.3.273`: the strict prior v0.3.272 12-pack identity gate is extended, matching the last verified reused original pack IDs, URLs, SHA-256 hashes and byte sizes. Since there are no source asset changes, this release must NOT request multi-GB redownloads. CI aborts if any original pack identity changes.

## Tests / evidence

- `OUTFIT_RIG_V273_OK`: all three new outfits on four originally supplied character models (female/male 28-bone quad rigs, 66/82-bone enemy rigs), 12 combinations. Bone name, count, parents, rest transforms intact; 8/10/10 meshes, no duplication, safe show/hide/re-equip, zero dynamic shadows.
- `OUTFIT_WISDOM_V273_OK`: no permanent original score mutation or stacked bonus; Cleric WIS score +2, +1 derived spell attack, +1 save DC, +1 preparation limit, War Priest resource maximum without free recharge, Wizard INT casting unchanged. Correct 2014 AC for both armors and unarmored robe; inventory add/equip/unequip works.
- `OUTFIT_ARENA_V273_OK` with isolated user data and simulated mobile environment: pause-menu preview leaves AC, WIS and inventory unchanged; explicit grant does not duplicate; real equip changes Cleric WIS/spell DC/War Priest and restores on switch; original `hero.cfg` unchanged; all three enemy armor samples present.
- Existing `MOBILE_COMBAT_ARENA_V271_OK` and `LEATHER_PLACEHOLDER_V271_OK` regressions passed.
- Existing `CLASS_CASTING_CANDIDATE_OK`, inventory-tabs, `REST_WORLD_V261_SMOKE_PASS`, `WORLD_COMBAT_V257_OK` and `INVENTORY_DESKTOP_LAYOUT_OK` passed in isolated Godot user data.
- Six **actual OpenGL 960×540 GPU captures** on Stormfather inspected for female and male Chain Shirt, Chain Mail and Robe. Silhouettes are distinguishable but intentionally blocky and unfinished. These are low-detail placeholders, not final skinned armor or final visual-art QA. Temporary images are not committed.
- `DISPLAY_ONLY_FINGERPRINT_V242_OK`, `CONTENT_FINGERPRINT_V272_OK`, Python syntax and git diff whitespace checks passed.

## Open gates

- Original animation-compatible skeletons are not altered, but real animated armor clipping and physically rendered appearance on an Android device are **not verified**.
- The GitHub CI Android/Windows signed builds, published APK/ZIP/updater manifests, and original-pack no-redownload assertions remain **PENDING** until the replacement run and release assets are verified.
- Enemy arena sample armor is visual-only: enemies retain their existing creature AC. Player-equipped Chain Shirt and Chain Mail use actual 2014 AC.
- This release adds *one example each*, not all medium/heavy armors or high-resolution clothing. Final skinned/deforming armor requires a correct user-supplied compatible rig and full bone maps as per `AGENTS.md`.
