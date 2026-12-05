# Forests of Hell — Master Development Plan

**Updated:** 2026-12-02 | **Repository:** `cosmerearchives-creator/Android-DnD-Roguelike` / `main` | **Rules baseline:** 2014 D&D 5e and approved 2014-era supplements.

## How to use this document (mandatory before proposing work)

This is the **single index of approved gameplay planning** across chats. Read this file, `AGENTS.md`, `HANDOFF.md`, `IMPLEMENTATION_STATUS.md`, `ROADMAP.md`, `DESIGN_DECISIONS.md` and relevant topic documentation **before planning or development**. Search existing approved entries first; do not ask to reapprove settled decisions, and do not restart completed work. Append a dated decision here during each approved planning session. User preference: **get a playable level-one game working; avoid exhaustive edge cases and repeated individual approval of minor racial/environmental traits**.

**Statuses are independent:**
- **APPROVED** = user agreed on design; not proof of source implementation.
- **SOURCE-CONNECTED** = a runtime caller is documented/audited; not a complete hardware/release guarantee.
- **PARTIAL** = some calls or rules exist; remaining gaps explicitly listed.
- **TESTED** = named tests passed in a recorded environment; not a phone verification.
- **RELEASE-VERIFIED** = tagged signed Android APK, Windows ZIP and update manifests independently inspected.
- **DEFERRED** = not a blocker to playable level-one scope.
- **CONFLICT / UNVERIFIED** = reconcile source and published evidence before relying on it.

Never use a phase number alone as an identifier: the original racial 10-phase order, the subsequent level-one gameplay sequence and this planning sequence differ. Use **mechanic names** and the dates below. Do not infer that a feature is implemented just because it appears in a racial trait catalog or character sheet.

## Playable level-one milestone / priorities

A playable level-one character must have selectable race/subrace, ability scores, proficiencies, meaningful stats, action/combat systems, racial effects that matter immediately, class and starting equipment, functional necessary spells/abilities, basic exploration/stealth/rest, and practical PC/Android controls. Prioritize class gameplay over obscure environmental edge cases. Preserve the existing update/download architecture and optimize Android performance without downscaling user textures or substituting rigs.

**Near-term sequence (planning, NOT implementation authorization):**
1. Reconcile Phase-5 stealth/detection repository discrepancy and any more recent code/release before relying on it.
2. Implement only the approved **missing racial combat features** through existing shared combat/rest/actions; avoid duplicating connected features.
3. Complete necessary basic racial mobility, Hide eligibility and core active racial features; defer specialized stone/terrain/animal/lore/crafting edge cases.
4. Reuse the **already-approved racial spellcasting plan**; implement its minimum viable shared casting engine if missing.
5. Plan and implement **level-one classes**, backgrounds and starting gear; test a full level-one play loop.
6. Put follow-on environment, advanced spellcasting, environmental detection, and comprehensive interactions in backlog rather than blocking playable milestone.

## Existing baseline and source evidence

| Mechanic | Plan status | Implementation evidence / remaining work |
| --- | --- | --- |
| Full race/subrace roster, original fixed racial ASI, size/speed, racial choices/proficiencies | APPROVED | SOURCE-CONNECTED/PARTIAL, v0.3.255–256; some choice/feat/level pathways incomplete |
| 2014 rolled ability scores (4d6 drop lowest), full rerolls and assignments; base scores/modifiers, proficiency, skills, AC and typed damage | APPROVED | SOURCE-CONNECTED, v0.3.256; class/background/feat and some NPC stats incomplete |
| Advantage/disadvantage, saves, conditions, concentration, grapple/shove, Dodge/Dash/Disengage, opportunity attacks, separate action/bonus/reaction budgets | APPROVED | SOURCE-CONNECTED/PARTIAL v0.3.257; tests are not comprehensive UI/device verification |
| Combat pacing: six game seconds per action at 1×/2×/3×; movement/animation remain real-speed, attacks may interrupt animations | APPROVED | SOURCE-CONNECTED v0.3.260, local smoke; 6/3/2 seconds wall-clock |
| World clock: Day 1 8 AM, 1:1, pause when app/UI paused/offline; bright 8AM–4PM, dim 4–8AM/4–8PM, dark 8PM–4AM, shade, Darkvision 60/120 ft, Drow daylight | APPROVED | SOURCE-CONNECTED v0.3.260; precise localized grayscale, lamps/weather/interiors deferred |
| Short rest 1h HD spending; long rest 8h HP/half spent HD recovery once/24h; eligible elven Trance 4h; food/water/exhaustion; shared rest resource recharge | APPROVED | SOURCE-CONNECTED v0.3.261, targeted smoke; water refill/encounter interruption and unique racial/class consumers incomplete |
| Passive/active Perception, Hide/Sneak, sound, NPC awareness, surprise, feedback | APPROVED planning from `Check Development Status` | **UNVERIFIED/NOT FOUND on audited main** as of 2026-12-02; source audit showed main v0.3.261 and no Phase 5; do not call it published without concrete commit/release |
| Character-based racial NPCs versus standard monster stat blocks | APPROVED | PARTIAL; hostiles use race visuals/some traits but mostly shared Bandit/test combat stats |
| Existing Fey Ancestry, saves/resistances, Lucky, vision, Trance and proficiencies | APPROVED | SOURCE-CONNECTED or PARTIAL; detailed audit in `docs/racial-passive-audit-2026-12-02.md` |
| Racial spellcasting | APPROVED planning from `Check Development Status` | **NOT YET VERIFIED IMPLEMENTED**; registered spells and generic concentration/rest backends alone do not equal playable casting |
| Level-one class selection/abilities and full starting equipment | FUTURE CORE MILESTONE | NOT VERIFIED COMPLETE; current Fighter baseline/class metadata cannot be treated as full class implementation |

## Approved stealth, perception, hearing and surprise — previously discussed, do not replan

- Passive Perception = 10 + WIS modifier + proficiency (double for expertise; ±5 for advantage/disadvantage), automatic checks vs hiding. Dim light, Darkvision and LOS reuse existing systems; hearing independent of visual sight.
- Active Search/Perception uses d20 + Wisdom/proficiency and action budget (6/3/2 seconds at 1×/2×/3×), versus Stealth or object DC; applies to player and NPC.
- Sneak toggles cautious/quieter movement; **Hide is a separate action** with Dexterity (Stealth), armor disadvantage, per-observer visibility, and checks for being clearly seen. Hidden attack reveals location and applies existing unseen attack rules.
- Visual detection depends on light, LOS and observer senses; hearing is event-driven for movement/attacks and does not automatically grant sight. NPC awareness: unaware → suspicious → searching → detected, investigate last known position.
- Surprise is per creature at encounter start, first round only, prevents actions/movement/bonus actions until first turn ends and reactions until that turn ends. Unseen attack advantage/disadvantage uses existing resolution, not a special surprise round.
- Existing racial stealth hooks planned: Wood Elf Mask of Wild, Lightfoot Halfling Naturally Stealthy, Goblin Nimble Escape, Bugbear Sneaky, Firbolg Hidden Step, etc. Shared NPC/player rules, performance-conscious caching and chunk-limited evaluation. No new art.
- Phase-5 approval is **design evidence**, not proof a v0.3.262 or later build exists. Source was absent from audited main; resolve discrepancy first.

## Approved racial combat features — Phase 6 (current conversation, 2026-12-02)

All eight below are **APPROVED PLANS, NOT IMPLEMENTED BY THIS SESSION**. Reuse shared damage, attack, rest, reaction and NPC pipelines. Approved detail is retained here to prevent repeating eight separate planning discussions.

| Feature | Approved gameplay contract | Implementation status |
| --- | --- | --- |
| 6.1 Half-Orc Relentless Endurance | Automatically survive eligible zero-HP damage at 1 HP except outright death; once/long rest; player and character-based NPC; persisted | CATALOG ONLY at audit |
| 6.2 Half-Orc Savage Attacks | +1 **weapon damage die** on melee weapon critical hits (e.g. greatsword 4d6→5d6), normal modifier unchanged, automatic unlimited | CATALOG ONLY |
| 6.3 Bugbear Long-Limbed | +5 ft reach on own-turn melee attacks including weapon's normal reach; not opportunity attacks; real-time action interpretation | CATALOG ONLY |
| 6.4 Bugbear Surprise Attack | Qualifying surprise, successful attack during first turn +2d6 (4d6 on critical); first-turn window 6/3/2 seconds, missed hit doesn't consume; once per encounter | CATALOG ONLY; depends on Phase-5 encounter/surprise code |
| 6.5 Halfling Lucky | Natural 1 reroll, must use new die; attacks, saves, checks, contested/concentration, opportunity and initiative where relevant; advantage/disadvantage one die; no damage dice | PARTIAL: attacks and repeated saves connected; other d20 call sites incomplete |
| 6.6 Goblin Fury of the Small | Damage + character level vs larger target (level 1 +1); once short/long rest; toggleable automatic use on qualifying successful attack/spell, conserve when off; no critical doubling | CATALOG ONLY |
| 6.7 Hobgoblin Saving Face | On failed attack/check/save, +1 per visible ally within 30 ft, max +5, short/long rest; optional auto toggle, spend only when can turn result into success; natural 1 attack still misses | CATALOG ONLY |
| 6.8 Goliath Stone's Endurance | Reaction 1d12+CON damage reduction, floor zero, once short/long rest, shared reaction cooldown; auto toggle, adjustable incoming-damage threshold, try vs lethal eligible damage | CATALOG ONLY |

**2014 comparison:** Core dice, restrictions, recharge and action costs are 2014-era race rules; auto-use/toggles and real-time 6/3/2 windows are game adaptations. Verify exact damage order/source editions during implementation, including feature triggers, and record any deviation rather than asserting identical tabletop behavior.

## Approved racial movement and environmental features — trimmed Phase 7

- **7.1 Powerful Build — APPROVED:** Orc, Bugbear, Firbolg, Goliath count one size larger for carrying, pushing, dragging and lifting. Use standard carrying capacity (STR × 15 lb, double for Medium Powerful Build); push/drag/lift (STR × 30 lb, doubled), inventory weight display; no optional variant encumbrance, no changes to actual size/grapple/reach.
- **7.2 Halfling Nimbleness — APPROVED:** All Halflings pass through larger creature spaces, difficult terrain cost, cannot intentionally finish inside occupied space; real-time collisions; no immunity to opportunity attacks.
- **7.3 Wood Elf Mask of the Wild — APPROVED:** may Hide while lightly obscured by *natural* phenomena (initially foliage); requires Stealth roll, no automatic advantage/invisibility; future rain/snow/mist weather deferred.
- **7.4 Lightfoot Naturally Stealthy — APPROVED:** Hide when obscured by a creature ≥1 size larger, observer-relative; still roll Stealth; movement can reveal.
- **7.5 Deep Gnome Stone Camouflage — DEFERRED by user priority:** no detailed terrain-by-terrain rule planning now; appropriate rocky-terrain Stealth advantage remains in source racial catalog for later.
- **7.6 Sea Elf Child of the Sea and 7.7 Goliath Mountain Born — BACKLOG for special environment interactions** unless required for near-term playable environment; preserve existing Goliath cold resistance as an approved project deviation and do not undo it.
- **Other minor environmental/stonework/animal/language/crafting mechanics — BACKLOG**, not level-one playable blockers. User specifically said: 'We are getting a playable game, not covering every edge case.'
- Features 7.1–7.4 are planned, **not proven source-implemented**. Avoid reopening their approval.

## Racial active abilities — approved roster and implementation dependency

These level-one traits are already accepted in `docs/racial-level1-approved-2026-12-01.md`; prioritize combat/exploration activations, use one shared racial HUD selector (one button if only one ability, expanded menu otherwise; passives never on button), spent resources greyed, recharge via existing rest engine and real-time action/bonus/reaction budgets.
- Orc Aggressive: bonus-action charge toward enemy, no extra attack.
- Goblin Nimble Escape: bonus-action Hide/Disengage. Firbolg Hidden Step: temporary invisibility.
- Eladrin Fey Step: 30-ft visible-location bonus-action teleport, short/long rest; Shadar-kai Blessing of Raven Queen: 30-ft teleport, long rest.
- Aasimar Healing Hands: healing equal to level once/long rest; racial Light cantrip uses spellcasting.
- Shifter Shifting: one minute, temporary HP and subrace effects (Beasthide, Longtooth, Swiftstride, Wildhunt); active action and conditions as previously approved.
- Goliath Stone's Endurance, Goblin Fury of the Small and Hobgoblin Saving Face are specifically documented above.
- Levels 3+ upgrades, advanced creature interaction, crafting and purely descriptive racial abilities are not blockers to playable level one.
**Status:** trait catalog exists; activated behavior generally unimplemented/unaudited as of latest racial audit. Do not reinvent established save/vision/trance/proficiency rules.

## Racial spellcasting — ALREADY APPROVED, do NOT repeat Phase 9 planning

From prior conversation **`Check Development Status`** (December 1, 2026), user approved:
1. A racial spellcasting ability for each eligible race/trait; the appropriate ability modifier feeds spell attack and spell save DC.
2. Spell range, duration, valid targets and concentration handled by shared spell mechanics.
3. Racial cantrips have unlimited uses; level-gated racial spells use the approved short/long rest recharge as applicable.
4. Racial spells do **not** consume class spell slots and do not depend on a spellcasting class.
5. Spellcasting UI integrates racial spells alongside class spells; preserve action economy and existing concentration framework.

At level one the approved racial catalog includes High Elf chosen Wizard cantrip (INT), Drow Dancing Lights, Tiefling Thaumaturgy, Aasimar Light, Forest Gnome Minor Illusion, Githyanki/Githzerai invisible Mage Hand (INT/WIS respectively), and Firbolg Detect Magic/Disguise Self where eligible. Do not assume source spells can be cast merely because trait IDs and concentration code exist. More advanced/later racial spells stay level-gated/deferred. **Plan approved; source implementation not verified.**

## Level-one class development — upcoming core planning, not yet approved in detail

Next major design work after minimal racial/combat/casting integration: class selection and class-specific level-one abilities, Hit Dice/recharge and proficiencies, starting inventory/equipment and backgrounds, class spell slots/cantrips if applicable, basic level-one combat and rest smoke loop. Use 2014 rules, existing weapon/armor rules, character creation and class-keyed Hit Dice; confirm which classes/individual features need new approval before implementation. **Do not invent exact class decisions not previously settled.**

## Open discrepancies, publication and testing requirements

- **Remote truth at document consolidation:** locally inspected `main` at `aaf85e6`, v0.3.261/versionCode 282. Most recent commit was a **documentation-only racial audit**. The earlier user-reported Phase-5 release was not on audited local/remote main; verify remote/CI/tag before assuming source presence.
- Existing connected Fey Ancestry must **not** be reimplemented. Halfling Lucky and initial racial save tags need completion; racial NPCs are not yet fully levelled/class-based.
- Android Normal-world lag/crash and real PC/phone visual/runtime validation remain separate issues; no theoretical plan claims they were fixed.
- No asset work or gameplay implementation is authorized merely by updating this planning document. Skeletons and bone maps are user-supplied; missing/incompatible appropriate rig blocks any future required asset integration. Never downscale/compress original textures.
- **Documentation consolidation itself:** files/instructions only; no version bump, gameplay commit, APK, PC ZIP or updater changes. A verified docs-only push is sufficient for this administrative task.

## Historical sources and precedence

1. `AGENTS.md` — permanent mandatory development/asset/test/publishing contract.
2. **This file** — consolidated approved planning index; newest explicit user decisions supersede earlier schedule suggestions while retaining history.
3. `docs/racial-level1-approved-2026-12-01.md` — original full racial roster/features and 10-phase historical order.
4. `docs/racial-passive-audit-2026-12-02.md` — source-grounded connected/partial/catalog-only traits.
5. `docs/character-rules-v0.3.256.md`, `docs/conditions-combat-v0.3.257.md`, `docs/world-clock-lighting-vision-v0.3.260.md`, `docs/rest-recovery-phase4-v0.3.261.md` — verified design/source scopes and recorded limitations.
6. Conversation **`Check Development Status`** — approved phase-5 stealth/perception plan and racial spellcasting; conversation details summarized here, but no repository implementation evidence implied.
7. Conversation continuing **2026-12-02** — explicit approvals for Phase 6 sections 6.1–6.8 and Phase 7 sections 7.1–7.4; direct instruction to stop exhaustive minor-feature planning.
8. `IMPLEMENTATION_STATUS.md`, `TEST_CHECKLIST.md`, `KNOWN_ISSUES.md`, release artifacts and Git history — objective proof of source/testing/publication, never inferred from planning.

**Update protocol:** After each new user approval, append a dated entry to the relevant section here, update `DESIGN_DECISIONS.md` when decision changes, `ROADMAP.md` when priority changes, and `HANDOFF.md` for resumption. Do not silently turn an approved entry into implemented/published. In Publishing, verify actual source/tests/release separately and update `IMPLEMENTATION_STATUS.md`, `TEST_CHECKLIST.md`, `CHANGELOG.md`, `KNOWN_ISSUES.md`, `ASSET_MANIFEST.md` as applicable.
## 2026-12-02 - Phase 8 core active racial abilities APPROVED
User approved the grouped Phase 8 package: Orc Aggressive, Goblin Nimble Escape, Firbolg Hidden Step, Eladrin Fey Step, Shadar-kai Blessing of the Raven Queen, Aasimar Healing Hands and Shifter Shifting. Reuse shared racial menu, action/bonus/reaction budgets, rest recharge, remaining-use indicators, movement/healing/condition systems and PC/Android parity. Unique new animations/VFX are not required for initial functionality. Preserve previously approved 2014-era trait rules. Planning only; no implementation claimed. Phase 9 casting already approved; next planning is Phase 10 level-one classes, scope pending approval.

## 2026-12-02 - Phase 10 class roster APPROVED
User approved all 12 original 2014 PHB classes as the target level-one roster: Barbarian, Bard, Cleric, Druid, Fighter, Monk, Paladin, Ranger, Rogue, Sorcerer, Warlock, Wizard. Shared character stats, proficiencies, ability menus, resources, rest and spellcasting foundations; level-one subclasses where required. Prioritize functional abilities over unique VFX and specialized interactions. Detailed shared class mechanics and individual gameplay groups remain planning proposals, not implemented.

## 2026-12-02 - Phase 10.1 shared class mechanics APPROVED
User approved class selection, starting HP equal to maximum class Hit Die plus Constitution modifier, class proficiencies and required skill choices, two class saving throw proficiencies, shared ability menu, resource/slot/rest tracking, level-one subclasses for Cleric/Sorcerer/Warlock, and standard starting equipment choices. Approved creator order: Race > Appearance > Class > Ability Scores > Proficiencies > Background > Starting Equipment > Review. Preserve 2014 rules and existing shared systems. Planning only; next proposed group is level-one martial class abilities.

## 2026-12-02 - Phase 10.2 martial classes APPROVED
User approved grouped level-one Barbarian Rage/Unarmored Defense, Fighter Fighting Style/Second Wind, Monk Martial Arts/Unarmored Defense, Paladin Lay on Hands/Divine Sense, Ranger Favored Enemy/Natural Explorer, Rogue Sneak Attack/Expertise/Thieves' Cant. Use 2014 rules and existing combat, healing, proficiency and detection systems. Specialized dialogue, language and advanced exploration deferred. Paladin and Ranger class casting starts at level two. Planning only; next proposed group is spellcasting classes.

## 2026-12-02 - Phase 10.3 spellcasting classes APPROVED
User approved grouped level-one Bard (CHA, Inspiration), Cleric (WIS, Domain), Druid (WIS, Druidic), Sorcerer (CHA, Origin), Warlock (CHA, Patron/Pact Magic), Wizard (INT, Spellbook/Arcane Recovery). Extend shared racial casting foundation with class spell lists, cantrips, known/prepared spells, slots, casting requirements, targeting, saves, concentration and duration. Pact slots recover on short/long rest; other slots normally long rest with feature exceptions. Shared spell UI shows availability, slots, requirements and concentration. Racial uses remain separate. Prioritize combat/healing/defense/utility over elaborate VFX and specialized interactions. Planning only; detailed subclass roster is next proposal.

## 2026-12-02 - First playable class build scope REVISED by user
First playable build is level one ONLY: Fighter, Wizard and Cleric. The other nine previously approved PHB classes remain future targets, not first-build requirements. Fighter subclasses start at level three and Wizard subclasses at level two, so neither is in current scope. Cleric requires level-one Divine Domain; proposed original seven PHB domains (Knowledge, Life, Light, Nature, Tempest, Trickery, War) with level-one benefits and domain spells. No higher-level class/subclass implementation. Shared class and casting foundations remain approved. This scope supersedes the earlier all-12 first-build proposal; planning only.

## 2026-12-02 - First playable Cleric domain APPROVED
User narrowed first playable level-one build to Fighter, Wizard and Cleric (War Domain ONLY). Other six original Cleric domains and nine other classes deferred for gradual expansion. War Domain uses 2014 level-one martial weapon/heavy armor proficiency, War Priest bonus-action weapon attack after Attack action (Wisdom modifier uses, minimum one, long-rest recovery), always-prepared Divine Favor and Shield of Faith outside normal prepared limit. No Channel Divinity, Guided Strike or other level-two-plus features. Supersedes prior seven-domain proposal. Planning only; no gameplay implementation authorized.

## 2026-12-02 - Initial background roster APPROVED
User approved Soldier, Sage and Acolyte as first playable build backgrounds, available to Fighter, Wizard and War Cleric without class restrictions. Other backgrounds deferred. Detailed background proficiency, equipment and feature handling is the next planning proposal. Level one only; no gameplay implementation authorized.

## 2026-12-02 - Phase 11 backgrounds and starting equipment APPROVED
Soldier: Athletics/Intimidation, gaming set and land vehicles. Sage: Arcana/History and two chosen languages. Acolyte: Insight/Religion and two chosen languages. All three available to every initial class; standard 2014 background gear/gold and alternate proficiency choices for duplicates. Record background social features, defer NPC/social interactions. Standard 2014 class starting equipment choices for Fighter, Wizard and War Cleric; add background gear, reuse inventory/equipment/proficiency systems and retain development testing chest. Planning only. Next: Phase 12 integrated playable level-one acceptance and testing.

## 2026-12-02 - Phase 12 acceptance APPROVED; first playable planning complete
User approved integrated level-one acceptance: character creation with existing approved race, Fighter/Wizard/War Cleric and Soldier/Sage/Acolyte; correct stats/HP/AC/proficiencies/saves/abilities; selected starting gear; combat and racial/class abilities; cantrips/level-one spells/slots/concentration; movement/stealth/perception/lighting/vision; rest recovery; persistence; stable responsive Android/Windows gameplay. Gameplay loop: create, equip, enter world, explore/fight, loot/manage resources, rest, save/continue. Defer level two+, additional classes/domains/backgrounds, multiclassing, feats, advanced quests/crafting/dialogue and specialized racial/environmental interactions. Planning scope complete; no gameplay implementation authorized by this approval. Before publishing reconcile Phase 5 source/release discrepancy, reuse existing verified systems, implement missing approved phases in dependency order, test and verify each gameplay release per AGENTS. First playable scope is level one only; do not expand it without user approval.
## 2026-12-02 — v0.3.262 Phase-5 stealth/Perception foundation (SOURCE CANDIDATE)
Confirmed remote main remained v0.3.261 before coding; original user-reported Phase-5 implementation was not present there. Added stealth_rules.gd and live world/NPC Hide, Search, passive Perception, hearing/awareness, last-known-location response, Hidden status and saved Stealth roll. New Godot rules and simulated Android/Windows world tests plus existing regressions; CI wired to run both new tests. This is **partial Phase 5**: surprise and Bugbear Surprise Attack are not complete, full racial Hide cases and advanced AI/awareness UI deferred. Scoped logic/scripts only; user art, skeletons, bone maps, textures/materials, animations and external packs untouched. Candidate version 0.3.262/code283; production signing, release ZIP/APK, update manifests, device performance and real phone tests require independent verification. Details: docs/stealth-perception-v0.3.262.md.

## 2026-12-02 — Build 1 class creator (v0.3.263 candidate; tested locally, publication pending)
Selectable Fighter, Wizard and War Cleric level-one identities, Soldier/Sage/Acolyte backgrounds, class/racial/background skills, duplicate handling, starting gear, generation-specific save keys and one-time gear grants. New catalog-only spellbook/pouch/focus; no GLB, skeleton, bone map or texture changes. Tests: BUILD1_CLASSES_CREATOR_INVENTORY_PASS isolated, CHARACTER_RUNTIME_V256_OK, REST_WORLD_V261_SMOKE_PASS, STEALTH_WORLD_V262_PASS, character rules/inventory tab checks. Combat-class abilities and spell effects remain deferred Builds 2-5. Physical Android/Windows checks and release verification pending. Important: early tests overwrote Windows Godot local test hero.cfg and inventory_v1.json; current state backed up .build1-private-save-backup, exact prior save unrecoverable from verified sources; subsequent tests isolated. See docs/class-creator-build1-v0.3.263.md.

## 2026-12-02 v0.3.263 production CI failure and test-only repair
Workflow run 46960985889 failed in import-and-export test stage on es://tests/inventory_v219_smoke.gd line 14, after class candidate suites passed. The historical v219 test wrongly assumed a Longsword exists in every player inventory, contradicting approved class-specific starting equipment. Updated only the test to assert 15 slots/four tabs, source item path, missing-image marker and item-model-holder independently of owned inventory. Reran on Stormfather Godot 4.5.1 isolated APPDATA/LOCALAPPDATA: inventory_v219_smoke.gd, uild1_creator_inventory_v263_smoke.gd, inventory_tabs_smoke.gd all passed in PC and simulated mobile (6/6, correct markers, exit0). Dummy-renderer warnings remain unrelated. No gameplay, assets, original skeletons, bone maps, textures, saves or version bump. Production workflow rerun and signed assets pending new commit; do not claim release verified.

## 2026-12-02 — v0.3.263 CI toolchain timeout and Blender portable recovery
GitHub production run 46966785154 for commit 4fe17a3 failed at Install Godot and Blender before any Godot game tests, after 35-minute step timeout, while Ubuntu 24.04 apt fetched Blender's large dependency tree. This is separate from the earlier inventory regression fixed in 4fe17a3. Updated .github/workflows/godot-android.yml to use the Blender Foundation official pinned 4.5.17 Linux portable archive verified using published SHA-256 and cached via actions/cache. Godot 4.5.1, game assets, skeletons, full bone maps, textures, Android signing and gameplay unchanged. Git diff --check and Git Bash syntax validation PASS. Full new CI, exports, signed installers, release and updater verification PENDING until GitHub success. Version still 0.3.263/code284. Run https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/actions/runs/46966785154.

## v0.3.264 Fighter Build 2
Second Wind and five Fighting Styles source-connected. User approved deferring Protection pending an allied combat target. See docs/fighter-build2-v0.3.264.md for scope and verification.

## v0.3.265 — Level-one Wizard and War Cleric
Shared spellcasting, preparation, slots, targeting, concentration, rituals and recovery are connected. Wizard spellbook and Arcane Recovery, plus War Cleric domain spells and War Priest, are available in the forest. All 41 in-scope catalog entries have gameplay paths. The 50 gp diamond and holy water are forest corpse loot. Spare the Dying is deferred until downed allies exist. See docs/spellcasting-v0.3.265.md for the current world boundaries and verification.


## v0.3.266 candidate — textured bodies, race heads and creator layout
Approved: use the new supplied 28-joint bodies as exported and adapt existing weapon clips to the supported joints while retaining all original clips. Race selection drives swappable textured heads. Start on Race, list classes and proficiency categories on the left, lay options out in two columns on Proficiencies, and repair the feet/inches ruler. Scope the loading work to forest entry. See docs/model-head-overhaul-v0.3.266.md for source integration and device validation status.

## 2026-12-03 - v0.3.267 universal Android touch scrolling (source candidate)
Approved universal touch usability for every ScrollContainer without per-screen patches. New touch_scroll_ui.gd policy runs from existing DesktopFullscreen autoload only on real mobile, watches dynamically added scrollbars/buttons, enables native touch-swipe passthrough with 8px drag deadzone, visible wide bronze/gold vertical grabbers, narrower horizontal strip bars that do not crop thumbnails. PC controls, existing UI artwork, game mechanics, skeletons, bone maps, textures, animations and content packs unchanged. Local isolated Godot 4.5.1 strict touch_scroll_universal_v267, touch_scroll_creator_v267 and touch_scroll_menu_inventory_v267 tests PASS, plus existing inventory tabs, unified menus and character runtime PASS. Headless synthetic finger drag could not verify actual Android gesture, so physical handset swipe/tap/slider testing is PENDING. Separate legacy creator_platform_v259 test fails locally on pre-existing model standing-plane and Goliath auto-framing despite no platform/camera changes; retain standard CI gate. Source/test scope docs/mobile-universal-touch-scroll-v0.3.267.md. Version 0.3.267/code288; CI, APK/Windows ZIP, updater manifests and installed device still PENDING until verification.

## 2026-12-03 — v0.3.268 alignment profile import/export (source candidate)
User-requested universal phone-to-PC alignment transfer implemented as a new main menu/Fitting Room Alignment Profiles screen, checksummed JSON schema 1, native FileDialog Save/Open JSON on Android (Android 10+ where native file provider supports it) and desktop, Android ACTION_SEND JSON-text share sheet, and clipboard copy/paste fallback. Includes original typed appearance.cfg (gender/race/style head/hair/beard/ears), weapon_fits.cfg (variant/hand/clip transforms, speed, grip), weapon_grip_anchors.cfg and equipment_fitting_presets.cfg; no user saves/inventory/quest progress, models, skeletons, bone maps, animations, materials or textures are exported or altered. Validates schema/hash/types/sizes; explicit import confirmation, unique dated backup of all files being overwritten and restoration on write failure. Import only affects current device, release defaults require review after user transfers exported profile. Local isolated strict export/import, compact-landscape layout and legacy menu/fitting/creator tests PASS; verified read-only export against copies of all four existing development fitting files. Physical Android native picker/share/clipboard behavior NOT VERIFIED, and full signed CI and updater manifests PENDING. Full handoff docs/alignment-profile-transfer-v0.3.268.md. v0.3.268/code289; no content-pack replacements.

## 2026-12-03 — v0.3.269 textured Goblin skin/body palette repair (candidate)
User-supplied Android screenshot showed olive Goblin head with peach torso; choosing race/Appearance skin color did not visibly recolor. Source code adds clickable RaceSkinSlot0-5 swatches, retains Appearance custom skin ColorPicker; uses existing skin-marking pass as a conditional skin-only recolor on original 28-bone quad body + supplied full-resolution textured Goblin head (separately calibrated peach/olive UV atlas references, original eye/clothing masks). Preserves PBR albedo/normal/metallic/roughness, supplied GLBs, complete 28/66/82-bone original skeleton maps, hairstyles, animations, fur/pattern for other races. No assets changed. Local isolated strict UI/swatches/persistence, original quad GLTF, and full female/male runtime material/bone test PASS; old wrist/pattern/fur/face/head tests PASS. Legacy ear_appearance and appearance_v214_ui old assertion checks predate 28-bone quad/updated creator and fail in a clean profile; neither is a production gate. Physical Android pixel match, CI Android/Windows signed export, release/updater verification PENDING. Details docs/goblin-skin-tone-v0.3.269.md. VersionName 0.3.269, code290.

## 2026-12-03 - v0.3.271 source candidate: lightweight combat test arena and rigid Leather Armor
Approved: a dedicated main-menu Mobile Combat Test Arena (40m procedural 64x64 textured floor, four collision boundaries, one fixed shadowless sun, 3 existing full-quality respawning humanoid enemies, no forest terrain/cover/scenery) sharing current attack, animation, spellcasting, mobile HUD and equipment code. Android does not prefetch forest assets at menu; normal forest prefetch still occurs on forest entry. First Leather placeholder: seven minimal rigid mesh parts attached directly to existing, fully preserved supplied 28/66/82 bone rigs; no skeleton invented or edited, all original bone maps and texture resolutions intact. Older skinned 66/84-bone leather assets are not falsely remapped to the 28-bone quad rigs. Equipped real Leather works with existing AC, while arena's toggle is VISUAL ONLY with no inventory or AC effects. Arena combat HP/rest/clock/quest state cannot overwrite forest saves. Tested: ARMOR_RIG_AUDIT_PASS, LEATHER_PLACEHOLDER_V271_OK, MOBILE_COMBAT_ARENA_V271_OK (PC/mobile simulation), existing rest/stealth/character/inventory/menu regressions, plus actual rendered 960x540 OpenGL Leather preview inspected. CI tests added. Fixes unrelated baseline HUD indentation compile issue. Physical Android performance/touch and final signed build, APK, Windows ZIP and updater manifest still unverified. Full evidence: docs/mobile-combat-test-arena-leather-v0.3.271.md. Version 0.3.271/code292. No existing GLB, textures, PBR, animations or bone maps changed.

## 2026-12-03 — v0.3.271 CI music/compact installer repair (source-tested; release pending)
The approved leather placeholder and mobile combat arena remain unchanged. The first v0.3.271 production run 47146779139 failed before packaging: first-import MP3 preloads prevented ForestLoading/HUD compiling. Lazy ResourceLoader MP3 imports and explicit compact-installer include filters repair this; the exported Windows PCK music smoke now passes. No gameplay mechanic or source art changed; CI rerun, APK/Windows/update verification and real phone remain pending. See docs/ci-audio-import-compact-export-v271.md.

## 2026-12-03 — v0.3.272 source hotfix: reuse cached packs, no re-download
No change to the approved character, arena or armor mechanics. Source-only release correction to the incremental content planner: v0.3.271 accidentally changed all six fingerprints when installer MP3 rules changed. v0.3.272 uses byte-identical published content generator baseline; compares published v0.3.269 pack identities and fails publishing if any would change. Preserves all original head/body meshes, skeletons, bone maps, materials, textures and animations. Local script regression PASS; CI Linux 12-pack matching and signed APK/ZIP/updater still pending. Details docs/restore-content-cache-v0.3.272.md.

## 2026-12-03 — v0.3.273 medium/heavy placeholders and Wisdom Robe
APPROVED and SOURCE-IMPLEMENTED: add medium Chain Shirt (AC 13+DEX max2), heavy Chain Mail (AC16/STR13 Stealth disadvantage), custom unarmored Wisdom Robe (+2 WIS SCORE when Body-equipped, not +2 directly to modifier). Shared original verified bone maps, per-instance low-poly rigid geometry; no source texture/rig changes or content-pack replacements. Arena includes cosmetic previews and explicit inventory grant for testing. Spell attack/DC, prepared limit, healing and War Priest use effective WIS, original hero scores never saved over. Local original 28/66/82-bone and 2014 spellcasting/arena/inventory/rest/combat regressions pass; CI, signed release and on-device animation QA remain pending. Full evidence: docs/outfit-placeholders-v0.3.273.md.


## 2026-12-03 — Final character creation validation APPROVED
Require all mandatory race/class/background choices, rolled score assignments, proficiency choices, starting equipment and applicable cantrip/spell selections before entering the world with a new character. Review highlights missing choices and links to the relevant creator section; appearance remains optional with defaults. Reuse existing validation and extend it for future classes. Rules-accurate requirements, adapted UI. Planning only; source coverage not yet audited, no gameplay implementation authorized. Next planning topic: detailed level-one Barbarian Rage integration (existing general martial approval retained).


## 2026-12-03 — Barbarian Rage detailed integration APPROVED
Level 1: bonus action activation/voluntary termination, two uses per long rest, 10 combat cycles maximum (60/30/20 real seconds at 1x/2x/3x), +2 Strength-based melee weapon damage, resistance to bludgeoning/piercing/slashing, advantage on Strength checks/saves, no spellcasting/concentration, no benefits in heavy armor. Ends on unconsciousness or a completed cycle without hostile attack or damage taken since previous turn. Outside-combat activation permitted with same termination rules. Class ability UI shows uses/countdown. No unique animation/VFX required initially. Rules-accurate mechanics, adapted real-time handling. Planning only. Next: Barbarian Unarmored Defense integration.


## 2026-12-03 — Barbarian Unarmored Defense and clothing classification APPROVED
Unarmored AC = 10 + DEX modifier + CON modifier; shields compatible; no stacking base AC formulas; armor switches to applicable armor calculation; recalculate on equipment/ability changes; show calculation in stats; independent of Rage. Ordinary clothing, robes (including Robe of Wisdom), traveler's/common clothes and vestments are clothing, not armor. Apply classification consistently to future unarmored class features; shields separate. Rules-accurate. Planning only; no source implementation or testing. Next: Bard Bardic Inspiration detailed integration.


## 2026-12-03 — Bardic Inspiration detailed integration APPROVED
Bonus action, another creature able to hear within 60 ft, d6, 10 game minutes, CHA modifier uses (minimum one), long rest recovery, one die held per recipient, no self-target. Eligible ally selection and status countdown. Automatically expend on a failed attack/check/save when bonus can convert failure to success; never on already successful rolls. Adapted automatic expenditure. Full functionality depends on allies/companions. Planning only. Next: Druid Druidic language.


## 2026-12-03 — Druidic APPROVED
Automatically grant/store/display Druidic at creation. Future hidden environmental messages automatically detected and understood by Druidic speakers within detection range; others DC 15 Wisdom (Perception) to notice, no automatic translation. Environmental and dialogue interactions deferred. Wild Shape/subclasses outside level-one scope. Rules-accurate. Planning only. Next: Druid metal armor restriction.


## 2026-12-03 — Druid metal armor restriction APPROVED
Separate material classification from equipment category. Prevent Druids equipping metallic armor/shields; allow carrying/selling them, metal weapons, clothing and nonmetallic armor/shields. Explain restriction in tooltips. Support future nonmetallic medium armor variants and reuse material data for crafting. Adapted enforcement of 2014 class tradition. Equipment material audit pending. Planning only. Next: Monk Unarmored Defense.


## 2026-12-03 — Monk Unarmored Defense APPROVED
AC = 10 + DEX modifier + WIS modifier when no armor or shield equipped. Clothing and magical robes compatible, including Robe of Wisdom. Reuse shared nonstacking base AC system and recalculate on equipment/ability changes. Rules-accurate. Planning only. Next: Monk Martial Arts.


## 2026-12-03 — Monk Martial Arts APPROVED
While unarmored, without shield and using only unarmed strikes or monk weapons (shortswords/simple melee weapons lacking heavy and two-handed properties), automatically choose better STR/DEX modifier and normal damage or d4. After eligible main attack enable bonus-action unarmed strike, optionally automatic via existing combat automation, consuming cycle bonus action; use 6/3/2-second cycles. Disable on incompatible equipment. Rules-accurate with adapted automation. Verify provided unarmed animations before implementation. Ki/subclasses deferred beyond level one. Planning only. Next: Paladin Divine Sense.


## 2026-12-03 — Paladin Divine Sense APPROVED
Action, 60 ft circular radius, 1 + CHA modifier uses per long rest, lasts through end of next combat cycle. Detect celestial (gold), fiend (red), undead (purple) locations/types including hidden/invisible creatures not behind total cover, without revealing specific identity or alerting/initiating combat. Consecrated/desecrated objects/places deferred until environmental metadata exists. Rules-accurate with adapted visual feedback. Verify creature metadata and total cover during implementation. Planning only. Next: Paladin Lay on Hands.


## 2026-12-03 — Paladin Lay on Hands APPROVED
Action, touch, healing pool 5 HP per Paladin level, full long-rest recovery. Self or eligible nearby creature, no effect on undead/constructs. Automatically spend min(missing HP, remaining pool); separate cure disease/neutralize poison options costing 5 points per disease/poison. Show remaining pool in class ability UI. Companion healing and disease interactions depend on corresponding systems. Rules-accurate pool with adapted automatic expenditure. Planning only. Next: Ranger Favored Enemy detailed integration.


## 2026-12-03 — Ranger Favored Enemy APPROVED
Require one eligible creature type or two humanoid races during creation; one language spoken by favored enemies if applicable. Advantage on Survival tracking and Intelligence recall checks concerning favored enemies, no attack/damage bonus. Store/display selections and use shared creature/race metadata; connect existing applicable checks, defer unavailable tracking/knowledge interactions. Rules-accurate 2014. Planning only. Next: Ranger Natural Explorer.


## 2026-12-03 — Ranger Natural Explorer APPROVED
Require one favored terrain from Arctic, Coast, Desert, Forest, Grassland, Mountain, Swamp, Underdark, all selectable even before environments exist. Double proficiency for proficient Intelligence/Wisdom checks related to favored terrain (no duplicate doubling). For qualifying travel of at least one hour: difficult terrain does not slow group travel, cannot get lost except magically, remain alert during travel activities, solo stealth at normal pace, double food foraging, tracking reveals numbers/sizes/recency. Travel benefits not ordinary combat movement. Shared region terrain metadata; defer unsupported navigation/foraging/travel/tracking systems. Rules-accurate with digital adaptation. Planning only. Next: Rogue Expertise detailed integration.


## 2026-12-03 — Rogue Expertise APPROVED
After background/proficiency choices, select two distinct proficient skills or one proficient skill and proficient thieves' tools. Include race/class/background skills. Display Expertise separately, automatically double proficiency on applicable checks through shared nonstacking system. Store tool expertise pending tool interactions. Rules-accurate 2014. Planning only. Next: Rogue Sneak Attack detailed integration.


## 2026-12-03 — Rogue Sneak Attack APPROVED
Automatically apply 1d6 extra weapon-type damage on first qualifying finesse/ranged hit per turn: advantage, or another non-incapacitated enemy of target within 5 ft and no disadvantage. Misses do not consume; critical doubles dice; separate combat feedback. Regular reset at 6/3/2 seconds; future reactions may qualify on another creature's turn. Rules-accurate with adapted timing/automation. Ally positioning and reactions dependencies. Planning only. Next: Rogue Thieves' Cant.


## 2026-12-03 — Rogue Thieves' Cant APPROVED
Automatically grant/store/display Thieves' Cant at creation. Reuse shared language/hidden-message infrastructure for future secret dialogue and automatic recognition of coded environmental symbols within detection range. Spoken secret messages take four times ordinary speech duration under 2014 rules. Defer dialogue/environment interactions until supported. Rules-accurate. Planning only. Next: Sorcerer Draconic Bloodline ancestry.


## 2026-12-03 — Sorcerer Dragon Ancestor APPROVED
Mandatory Draconic Bloodline ancestry choice: Black/Copper acid, Blue/Bronze lightning, Brass/Gold/Red fire, Green poison, Silver/White cold. Automatically grant Draconic; double applicable proficiency on Charisma checks interacting with dragons; store/display ancestry and elemental metadata. No mandatory appearance changes, elemental resistance or bonus elemental damage at level one. Dragon dialogue deferred. Rules-accurate 2014. Planning only. Next: Draconic Resilience.


## 2026-12-03 — Sorcerer Draconic Resilience APPROVED
Automatically add 1 maximum HP per Sorcerer level, including first; unarmored base AC 13 + DEX modifier, compatible with clothing/robes, disabled by armor. HP bonus independent of armor. Shared nonstacking alternative AC formulas and stat recalculation. No mandatory cosmetic scales. Rules-accurate gameplay, adapted cosmetics. Planning only. Next: Wild Magic Surge.


## 2026-12-03 — Sorcerer Wild Magic Surge APPROVED
Automatic d20 check after eligible level-one-or-higher Sorcerer spell, maximum once per turn; natural 1 triggers random surge (5%). No cantrips or extra slot cost. Eventual original 50-effect table; initially random selection among supported effects only, defer unsupported effects. Combat log identifies results. Adapted DM discretion and initial table. Planning only. Next: Tides of Chaos.


## 2026-12-03 — Sorcerer Tides of Chaos APPROVED
Toggle reserves advantage for next eligible attack/check/save benefiting from it; preserve if already advantaged, cancel disadvantage when applicable. One use per long rest; next eligible level-one-or-higher Sorcerer spell after expenditure guarantees Wild Magic Surge and restores use. Adapted automatic DM discretion. Planning only. Next: Warlock Pact Magic.


## 2026-12-03 — Warlock Pact Magic APPROVED
CHA casting, two cantrips and two known spells at level one, one level-one Pact Magic slot separate from ordinary slots, recovered on short or long rest at permitted rest locations. Mandatory patron selection; expanded patron lists add choices, not automatically known spells. Distinct slot display; reuse targeting/concentration/casting infrastructure. No preparation. Invocations and Pact Boons deferred beyond level one. Rules-accurate 2014. Compatibility audit pending; planning only. Next: Archfey Fey Presence.


## 2026-12-03 — Archfey Fey Presence APPROVED
Action, directional 10-foot cube originating from Warlock, area preview, choose Charm or Frighten for affected creatures, individual Wisdom saves against spell save DC, respect immunities, duration through end of next turn. Shared one use per short/long rest; no concentration or slot. Reuse condition systems. Rules-accurate with adapted targeting. Verify area targeting and condition/friendly interactions. Planning only. Next: Fiend Dark One's Blessing.


## 2026-12-03 — Fiend Dark One's Blessing APPROVED
Automatically grant temporary HP equal to Warlock level + CHA modifier (minimum 1) when Warlock reduces hostile creature to zero HP, including attributed weapon/spell/damage-over-time kills. No cooldown or usage limit. Display temporary HP separately, absorb damage first, retain higher amount without stacking, clear on long rest. Rules-accurate with adapted automatic selection. Verify kill attribution and temporary HP handling. Planning only. Next: Great Old One Awakened Mind.


## 2026-12-03 — Great Old One Awakened Mind APPROVED
Automatically grant/store/display unlimited one-way telepathic communication to visible creatures within 30 ft that understand at least one language, no shared language or audible speech required. No mind reading/control, telepathic replies, hidden creature reveal, social advantage or hostility changes. Full dialogue integration deferred. Rules-accurate 2014. Planning only. Next: Cleric Knowledge Domain Blessings of Knowledge.


## 2026-12-03 — Standing planning authorization
User explicitly authorizes automatic approval of mechanics fully accurate to 2014 D&D 5e. Record each individually in permanent documentation without requesting confirmation. Continue requesting approval for meaningful adaptations, custom rules, balance changes and unresolved design choices. Preserve existing approvals; track unsupported dependencies separately. This does not authorize gameplay implementation or publication by itself.

## 2026-12-03 — Knowledge Domain Blessings of Knowledge AUTO-APPROVED
Two chosen languages and proficiency with doubled proficiency in two chosen skills from Arcana, History, Nature, Religion. Reuse shared Expertise and duplicate proficiency rules; require choices in creator. Domain spells Command and Identify always prepared, not counted against preparation limit. Rules-accurate 2014. Identify functionality pending verification. Planning only. Next: Life Domain.


## 2026-12-03 — Remaining Cleric rules-accurate features AUTO-APPROVED
Life: heavy armor proficiency; Disciple of Life adds 2 + spell level HP when a level-one-or-higher spell restores HP to a creature. Light: Light bonus cantrip if not already known. Nature: one chosen Druid cantrip counts as Cleric cantrip, proficiency in one of Animal Handling/Nature/Survival, heavy armor proficiency. Tempest: martial weapons and heavy armor proficiency. Trickery: action, touch willing creature other than self, advantage on Stealth checks for one hour or until reused. Level-one domain spells always prepared, excluded from normal preparation limit: Knowledge Command/Identify; Life Bless/Cure Wounds; Light Burning Hands/Faerie Fire; Nature Animal Friendship/Speak with Animals; Tempest Fog Cloud/Thunderwave; Trickery Charm Person/Disguise Self; War Divine Favor/Shield of Faith (existing approval retained). Preserve official mechanics; unsupported spells and ally interactions tracked as dependencies, not silently omitted. Planning only. Next unresolved adaptation: Light Warding Flare reaction automation, then Tempest Wrath of the Storm.


## 2026-12-03 — Light Cleric Warding Flare APPROVED
Automatic toggle triggers reaction before outcome of eligible attack by visible creature within 30 ft; impose disadvantage, skip already disadvantaged attacks and creatures immune to blindness. WIS modifier uses (minimum one), long-rest recovery. Adapted reaction automation. Planning only. Next: Tempest Wrath of the Storm reaction automation.


## 2026-12-03 — Tempest Wrath of the Storm APPROVED
Reaction when visible creature within 5 ft hits Cleric; 2d8 lightning or thunder, Dexterity save against spell save DC for half, WIS modifier uses minimum one per long rest. Automatic Off/Lightning/Thunder settings, require available reaction and use, respect resistance/immunity. Adapted reaction automation. Planning only. Next: shared reaction priority when multiple eligible reactions compete.


## 2026-12-03 — Shared automatic reaction priorities APPROVED
Per-character saved enable/disable and reorder settings for available reactions. Highest-priority enabled eligible reaction wins simultaneous triggers; one reaction until start of next turn. Preserve individual trigger timing and resource requirements. Adapted automatic handling; compatibility audit pending. Planning only. Next: spellcasting component handling audit and unresolved adaptations.


## 2026-12-03 — Spellcasting components APPROVED
Enforce verbal speech, somatic free hand and material requirements automatically; appropriate focus/pouch substitutes ordinary non-costly non-consumed materials, actual costly/consumed ingredients required and consumed quantities removed on cast. Respect racial exemptions and official same-hand somatic/material handling. Grey out unavailable spells with reason. Component pouch unlimited ordinary non-consumed materials. Audit metadata, hand occupancy and focus compatibility. Planning only. Next: ritual casting timing and interruption.


## 2026-12-03 — Accelerated ritual casting APPROVED
Outside combat only, no designated rest area required. Confirm total casting time (normal + 10 minutes), short animation and advance world clock by full duration, applying elapsed effects and lighting. No slot or upcasting; enforce components and concentration during casting. Wizard ritual in spellbook need not be prepared; Cleric/Druid prepared; Bard known. Adapted time acceleration and combat restriction. Audit clock/concentration integration. Planning only. Next: longer non-ritual spell casting time handling.


## 2026-12-03 — Extended spellcasting times APPROVED
Outside combat reuse accelerated ritual clock advancement for extended non-ritual casting. In combat one-minute casts require ten cycles, ten-minute or longer casts unavailable. Show progress, reserve action each cycle, permit movement and otherwise eligible bonus actions/reactions, enforce concentration and voluntary cancellation; expend slot only on successful completion. Scale progress with combat speed. Adapted time acceleration/combat restrictions. Planning only. Next: spell area friendly-fire targeting.


## 2026-12-03 — Area spell friendly fire APPROVED
Apply spell-specific creature selection, friendly fire, caster inclusion, cover and feature exceptions. Preview affected area and highlight allegiance; warn but do not prevent manual harmful casts involving allies. Automatic casting avoids harmful area spells hitting allies or caster. Rules-accurate effects with adapted targeting assistance. Ally and area targeting audit pending. Planning only.


## 2026-12-03 — Spell targeting and automatic aiming APPROVED
Support self, individual creature, multiple creatures, directional area and ground location targeting. Offensive single target defaults to locked enemy; beneficial defaults to eligible self absent selected friendly target; directional defaults toward lock with manual adjustment; ground movable preview; multiple individual selections up to limit. Invalid targets consume no action or slot. Preserve spell-specific range, visibility, clear path, cover and creature requirements. PC and Android. Adapted interface; target-lock compatibility audit pending. Planning only.


## 2026-12-03 — Persistent spell areas APPROVED
Track world location, duration and caster independently of chunk visuals. Restore unexpired effects on reload; render only loaded areas. Apply spell-specific entry/exit/turn triggers, movement permissions, stacking, immediate concentration termination and elapsed duration outside combat. Rules-accurate effects with adapted chunk persistence/rendering. Audit existing spell areas and chunk persistence. Planning only.


## 2026-12-03 — Spell upcasting interface APPROVED
Official eligible higher slots and spell-specific scaling, cantrip character-level scaling. Configurable Lowest Available (default), Highest Available and Manual slot selection; manual previews incremental benefits. Separate Pact Magic resources, official multiclass interactions deferred until multiclassing. Adapted interface; higher-level tests deferred. Planning only.


## 2026-12-03 — Spell preparation interface APPROVED
After long rest offer optional preparation interface; retain previous valid choices by default, display capacity and available spells, include mandatory domain spells outside capacity, advance clock for required preparation time when changing list, lock confirmed/skipped selections until next long rest. Preserve class-specific official preparation limits. Audit and reuse existing functionality. Planning only. User also approved finishing remaining racial, equipment and combat planning before development, with smaller testable publishing batches.


## 2026-12-03 — Spellcasting focus equipment APPROVED
Class-appropriate focuses: Bard instrument, Cleric holy symbol, Druid druidic focus, Sorcerer/Warlock/Wizard arcane focus; component pouch for all. Staff/wand/rod/orb and druidic focus appropriate hand, instrument required hands, holy symbol amulet neck or shield off hand, pouch waist. Preserve visible holy symbol exceptions, official component handling and dual-purpose focus weapons. Audit existing equipment; placeholders subject to asset restrictions. Planning only.


## 2026-12-03 — Spellbook and combat hotbar APPROVED
Dedicated known/prepared/racial spellbook, shared assignable hotbar for available spells, no assignment of unprepared spells, exhausted resources retain assignments but grey out, show slots/uses/cooldowns, save per character. Expandable Android hotbar and configurable PC shortcuts. Reaction entries open automation settings, not invalid manual casting. Reuse existing controls; layout and slot count subject to screen testing. Custom interface preserving 2014 rules. Planning only.


## 2026-12-03 — Armor equipping and removal APPROVED
Outside combat accelerate world clock for official don/doff times: light 1/1 min, medium 5/1 min, heavy 10/5 min; short animation. Clothing/robes immediate outside combat. No body armor/clothing changes during combat; shield don/doff one action. AC and bonuses update on completion; inventory management remains available. Adapted time and combat restrictions. Audit existing equipment timing. Planning only.


## 2026-12-03 — Combat weapon switching APPROVED
One free object interaction per 6/3/2-second combat cycle; draw, sheathe or combined main/secondary switch consumes it, dropping free, additional interactions action. Shield equip/remove action. Two-handed weapons require both hands available. No attack cooldown reset or extra attacks. Outside combat unrestricted. Adapted combined switch; audit attachment and animation compatibility. Planning only.


## 2026-12-03 — Ammunition and thrown weapons APPROVED
Consume compatible ammunition per attack including misses, auto draw from inventory, prevent firing without ammo. Thrown weapons leave hand/inventory, retrieve from ground/corpses, auto ready identical spare when action economy permits. Postcombat Recover Ammunition advances clock one minute and returns half eligible expended ammunition; respect individual magical item rules. Firearms retain custom rules. Adapted inventory/recovery interface. Audit existing ammo and items. Planning only.


## 2026-12-03 — Magical equipment attunement APPROVED
Three attunement slots, official prerequisites and exclusive creature ownership, focused short rest to attune or voluntarily end, designated rest locations only. Equipment interface shows slots; retain attunement when unequipped, apply bonuses only when equipped if required. Ordinary +1/+2/+3 weapons no attunement unless item specifies. Custom Robe of Wisdom +2 WIS now planned to require attunement. Preserve official involuntary termination rules. Adapted rest restriction/custom item requirement. Planning only.


## 2026-12-03 — Consumable quick-use APPROVED
Potions (self/administer), antitoxin, basic poison application and healer kit require action; scrolls use spell casting time and official item-specific restrictions. Configurable HUD quick-use menu, inventory quantities, identical stack reuse, eligible beneficial self default, targeting/availability checks, saved per character. Outside combat no combat cooldown but normal usage time. Rules-accurate costs with custom UI. Audit existing item effects. Planning only.


## 2026-12-03 — Inventory carrying capacity enforcement APPROVED
All carried/equipped items and stack quantities count by weight; no arbitrary slot cap or variant encumbrance. Standard STR x15 lb carrying and x30 push/drag/lift, Powerful Build doubles, preserve size rules. Prevent pickups exceeding capacity; if capacity decreases, limit movement to 5 ft per cycle while excess remains within push/drag limit. Quest items use defined weights. Adapted enforcement. Audit weights and inventory. Planning only.


## 2026-12-03 — Equipment proficiency enforcement APPROVED
Allow nonproficient gear with warning, tooltips and stats penalties. Weapon/tool lack proficiency bonus; nonproficient armor/shield imposes official STR/DEX check/save/attack disadvantage and blocks spellcasting. Heavy armor unmet STR reduces speed 10 ft subject to racial exceptions. Recalculate stats and spell availability; preserve approved class restrictions. Rules-accurate with adapted warning UI. Audit existing enforcement. Planning only.


## 2026-12-03 — Death saving throws APPROVED (supersedes temporary immediate death)
At zero HP unconscious unless outright death or eligible survival feature; automatic death saves each 6/3/2-second turn, DC10, three successes stabilize, three failures kill, natural 1 two failures, natural 20 restores 1 HP. Official damage/critical/massive damage rules, healing, stabilization, reset counters and racial exceptions. Enemies may attack downed characters. Stable recovery 1 HP after 1d4 hours, accelerated world time when safe. Adapted real-time rolls/recovery. Downed state, enemy targeting and healing dependencies pending. Planning only.


## 2026-12-03 — NPC death saving throw policy APPROVED
Player, companions and friendly named NPCs use death saves; ordinary hostile NPCs and monsters die at zero HP; important enemies/bosses individually configurable. Eligible racial survival features precede death. No corpse loot or kill rewards before actual death; revival does not reset resources. NPC definitions may override defaults. Adapted DM discretion. Companion/downed NPC dependencies pending. Planning only.


## 2026-12-03 — Enemy action economy APPROVED
Shared action, eligible bonus action, reaction, free object interaction and movement budgets; scale cycles with game speed and stagger enemy schedules. AI respects racial/class abilities, spell slots, limited uses, conditions, equipment, concentration and cooldowns. No resource reset on target switching; preserve monster-specific actions/Multiattack. Adapted AI scheduling. Audit existing enemy AI. Planning only.


## 2026-12-03 — Combat resource persistence APPROVED
Combat awareness transitions do not reset action/bonus/reaction cycles, attack cooldowns, HP, temporary HP, spell slots, class/racial uses or concentration/durations. Enemy HP and spent resources persist through awareness loss and chunk unload/reload; save/restart cannot refresh limited uses. Respawned enemies are new creatures. Preserve individual recovery rules. Adapted world persistence; audit save/chunk/enemy state. Planning only.


## 2026-12-03 — Expanded level-one planning cycle COMPLETE / development sequence APPROVED
User approved seven publishing batches: (1) shared spellcasting systems; (2) remaining level-one martial classes; (3) remaining spellcasting classes and level-one subclasses; (4) outstanding racial abilities/passives; (5) equipment/inventory; (6) combat interactions, death saves and enemy AI; (7) comprehensive integration testing/fixes. Audit existing source and approved decisions before each batch; reuse completed work, implement missing approved mechanics, test, commit, build, publish and verify each gameplay update. Maintain permanent documentation and all supplied skeleton/bone map/texture restrictions, avoid unnecessary asset redownloads. Track companion interactions, specialized environmental spells, missing assets and physical Android performance as dependencies, not completed features. Level two+, multiclassing, advanced crafting, extensive dialogue and additional content deferred. Planning approval only, not implementation authorization. Next action upon explicit implementation request: audit and execute batch 1. No gameplay changes/tests in this planning cycle; release status must be freshly verified before development.


## 2026-12-03 — v0.3.274 Batch 1 and head fit presets

Batch 1 audit confirms the published Wizard/War Cleric shared casting foundation. The v0.3.274 work verifies that baseline, adds the approved per-head alignment presets, records the asset audit, and audits the expanded shared casting approvals. Keep subsequent batches gated on release verification. See docs/batch1-head-fits-asset-audit-v0.3.274.md.


## 2026-12-03 — v0.3.275 shared casting

Batch 1 second increment connects shared components/equipment, spellbook and saved hotbar, aim previews, slot selection, shared reactions and the extended-cast path. The current level-one class and world boundaries remain explicit. See docs/batch1-shared-spellcasting-v0.3.275.md.

## 2026-12-03 — v0.3.276 creator navigation loop hotfix (PUBLISHING CANDIDATE)
User authorized immediate correction of racial proficiency validation navigation. Keep all existing 2014 D&D 5e racial/class/background choices mandatory. Entering Proficiencies now chooses its first incomplete category; left category labels show selection counts and a right-panel category picker provides independent access. Previously selected class skills overlapping new racial choices reopen for reselection, and stale background skill replacements are dropped. The Review/Finish redirect now names the category to complete. Local Godot navigation, existing creator/inventory, and rules smoke assertions pass; production CI/release and physical Android completion are not yet verified. No skeleton, bone-map, texture, animation, or downloadable content-pack change.

## 2026-12-04 approved terrain replacement v0.3.277

**APPROVED / SOURCE-CONNECTED / LOCALLY TESTED / RELEASE PENDING.** Replace legacy terrain tiles and all active imported ground-cover layers with generic Grass, Dirt, Leaves, Moss, Mud and Rocks tiles, each with all 47 valid blob connections. Runtime uses a shared six-material atlas plus edge blending over fully covered 5-foot cells; authored 47-way PNG tilemaps are available independently but are not runtime TileMap nodes. Preserve unchanged original mesh/PBR sources in version control/content packs to prevent unnecessary re-download. Preserve world chunk streaming, collision, scenery, PC/mobile HUD and creator loop repair. See `docs/generic-ground-v0.3.277.md` for tests and gaps.


## 2026-12-04 — Approved minimal PC HUD and Testing Branch Room (LOCAL CANDIDATE)
User approved the reference HUD as the only persistent PC in-game HUD: top-centered compact 12-hour clock; bottom-center Sacred Flame/ability icon, Action 1/1 circle, Bonus Action 1/1 diamond, run/movement icon, red HP current/max and blue MANA current/max. Avoid ornate/extra persistent panels on PC; Android touch HUD remains unchanged. Mana is the approved non-slot resource: cantrips 0, spell level N costs N mana. For this step, create a standalone top-right main menu button `Testing Branch Room`, an isolated preset level-1 Human Cleric with Sacred Flame, and one distant enemy in a low-cost room. User-directed design review comes before any GitHub push. Local source and headless PC integration tests implemented; broader spell-slot backend migration and other combat redesign remain PENDING and require the next user-guided steps. No commit/release is authorized for this review cycle.


## 2026-12-04 — New inventory reference, 12 equipment slots (LOCAL CANDIDATE)
User approved attached 1600x900 black-background minimal inventory layout: centered 08:00 AM clock with gold horizontal rules, top Inventory / Actions tabs, 6 ability scores above player portrait, 6 equipment slots per side (12 TOTAL), right side Equipment/Items/Materials/Quests and 10x5 blank item grid, same bottom compact combat HUD. Press I to open/close. Exactly 12 EQUIPPABLE slots: left Head, Body, Main Hand, Left Ring, Waist, Hands; right Eyes, Cloak, Off Hand, Right Ring, Accessory, Feet. Backpack grid is STORAGE, not equipment slots. No implementation of Actions page yet: discuss after visual approval. Local Windows UI/scene and data mapping implemented and validated; NO GitHub publication authorized. Original save item ownership preserved, older equipped neck moved to accessory, wrists moved to hands where free; removed secondary gear remains as owned items.


## 2026-12-04 — Approved inventory character free camera (LOCAL)
User requested full mouse camera for inventory 3D character view: zoom in/out, move view up/down and across, orbit freely. Source-linked in minimal PC inventory. Controls: mouse wheel zoom, left drag orbit around character (yaw/pitch), right drag or Shift+left drag pan vertically/horizontally relative to camera, middle-click reset. The actual supplied model stays stationary; camera moves. Changes only the inventory portrait viewport, preserving equipment cells/Actions placeholder, texture and rig integrity. Local tests passed; no GitHub publication until user review.


## 2026-12-04 — APPROVED Actions screen casting type preference (PLANNING ONLY)
The Actions UI reference keeps 12 equipment slots and free 3D portrait, top Inventory/Actions tabs, actions/bonus actions sub-tabs, two rows of seven ability tiles, details, a `Casting Type` field and 0–9 keyboard bindings. User confirms `Casting Type` is persisted **independently for each ability**: `Instant`, `Hold`, or `Tactical`. Instant casts immediately toward selected target; Hold freezes caster position and pauses gameplay while held, with movable AoE reticle and release-to-cast; Tactical pauses, changes to overhead view, click target/ground, explicit Confirm then return. Chain Lightning targeting must display eligible 30-ft jumps from primary target. Hover ability + 0–9 assigns hotkey. Mana level-N spell costs N; cantrip 0; costs spent only on committed cast. Status DESIGN APPROVED / NOT IMPLEMENTED / NOT TESTED / NO COMMIT OR RELEASE. Keep user-guided local-first workflow and discuss next implementation step without assuming additional choices.


## 2026-12-04 — Actions/Bonus Actions PC first local implementation — SOURCE+TARGETED TESTED, UNPUBLISHED
User authorized Actions screen as ANY action, including a starting weapon attack, not merely spells. Local Godot source added a shared Actions/Bonus Actions panel (2x7 slots each), actual weapon GLB preview/selection, eligible class spells/features, details and Casting Type dropdown; select hover binding via 0–9, persisted per owner and per ability; active attack HUD reflects selected weapon model vs spell. Test Branch Room starts preset level1 Cleric with isolated mace plus existing leather placeholder, and Sacred Flame; 1=Mace Weapon Attack and 2=Sacred Flame on fresh test profile, same action/mana rules. Instant attacks now execute selected action, Hold pauses until left release with reticle, Tactical pauses & uses overhead view / Confirm button; cancel spends nothing and returns camera. User owner inventory file is not touched by test-room gear. Existing level1 casting resources migrated from spell_slots_1 to mana (2/2 for cleric/wizard), future level N costs N mana with known tier gates, cantrips free. Tests on PC headless passed for action UI/key save/casting types/bonus tab, actual world actions/tactical cancel/hold release, inventory camera and items; GPU action reference render 1600x900 succeeded, pending user visual playtest. Larger all-spell test inconclusive/stalled and separate legacy class test wrong autoload invocation failed; neither counts as passed. Existing asset quality/skeleton constraints unchanged; original skins/rig and weapon GLBs preserved; no commit/version bump/release due local review policy.


## 2026-12-04 Sacred Flame test fight locally implemented
Level-one Cleric test-room demonstration: actual 2014 Sacred Flame cantrip (60-ft visible target, cover ignored, DEX save; 1d8 radiant only on failed save, 0 mana, action cooldown) from PC selected action and 0-9 binding; Hold/Tactical reticle and Instant execution, no action on invalid or cancel. Existing original compatible ranged-cast animation reused; new procedural unrigged VFX + floating feedback + tiny synthesized chime, no texture/skeleton change. One hostile adventurer actively pursues and attacks. ESC restart test fight; test-specific closer camera doesn't alter global camera settings. Tests cover both forced save paths, real reticle, animation and effect, AI attack, NVIDIA GPU screenshot. Source/local preview only until user approves publishing.


## 2026-12-04 PC corpse loot reference locally implemented
The user-provided screenshot is the approved visual direction for PC corpse loot: black/gold clipped frame, skull+corpse title, 6x3 slots, selected border, full right item-detail panel, large Take All and Close, persistent clock/combat HUD behind overlay. Native runtime `corpse_loot_screen.gd` connected to current corpse loot in `world.gd` and `enemy_spawner.gd`; do not fabricate the screenshot's sample drops in production. Real weapon stats, original item atlas. Android retains existing UI. Practice-room loot is in-memory and resets on scene reload; real inventory unaffected. Automated functional and PC GPU visual local tests pass, not published.


## 2026-12-04 — PC pause menu user reference — locally implemented
User's 1600x900 mockup authorizes PC-only black/gold centered pause menu: Paused title/horizontal lines; gold Resume; Game Speed 1x/2x/3x gold selection; Settings; Return To Hub; Return To Main Menu. Implemented in `godot/pc_pause_menu.gd` and hooked to existing world speed/time/save/input handlers in `world.gd`. ESC both opens and closes, game physics/world clock pause, Resume restores mouse capture. Settings opens a PC-specific subpage with existing persistent master mute; Advanced links to original Rest/Wait/terrain/updater controls, preserving old functionality while keeping reference clean. Return To Main Menu uses the existing scene transition. No separate hub destination/handler exists; Return To Hub is displayed but disabled rather than misdirected. Android original pause UI untouched. User's previously agreed weapon display correction also applied: e.g. 1d10 Slashing -> 1-10 Slashing, 2d6 -> 2-12; underlying dice rolls unchanged. Tests: `pc_pause_reference_local.tscn`, `pc_pause_layout_local_smoke.tscn`, `pc_pause_gpu_capture_local.tscn`, `damage_ranges_local_smoke.gd`, Android HUD and loot/action checks PASS. Old `pc_platform_smoke.gd` fails an obsolete expectation for the removed top-row Lock button, unrelated to pause. Source and GPU screenshot LOCAL VERIFIED; no GitHub release, commit, build, or user visual acceptance yet.


## 2026-12-04 — Leather armor extraction current gate
Male/female leather armor approved as 4 slots each (head, body torso+upper legs, hands, feet), bare neck/knees/elbows. Rest/weight adaptation of supplied rigs explicitly permitted, preserving originals and all bone maps. Diagnostic geometry-only GLBs are NOT finished items.

## 2026-12-04 — Original UV preserving Valkyrie FBX separation (local test only)
User correctly identified the supplied Bronze Valkyrie textured FBX as already containing disconnected armor pieces. Exact original FBX imported Blender 5.3: 2468 vertices, 2582 original faces, one UV map, eight topologically disconnected loose mesh islands. Blender mesh separate(type=LOOSE) on working copy produced eight meshes (1003,389,389,261,163,163,50,50 vertices), preserving every original UV map and all source geometry. Original four source PBR PNGs (basecolor, normal, metallic, roughness) kept unchanged at 2048x2048. Clean source PBR export: G:/ChatGPT Projects/Forests of Hell/Leather Armor Extraction Review/Original FBX Disconnected Pieces/original_uv_eight_islands.glb (12,474,596 bytes), Blender project original_fbx_disconnected_pieces.blend and front/side/rear/individual images in same folder. Original source zip/FBX preserved untouched. No high-poly segmented GLB or lossy geometry reprojection needed. Godot import successful, eight meshes present, 3 embedded textures (base, normal, packed metallic-roughness) generated; 2048px source PNGs preserved unchanged on disk. Eight islands grouped in test viewer as body 00, boots 01/02, helmet 03, forearm guards 04/05, small attachments 06/07. Separate local-only game res://assets/armor_preview_local/valkyrie_original_uv_eight_islands.glb and res://tests/valkyrie_original_fbx_local_trial.tscn + script. Main launcher G:/ChatGPT Projects/Forests of Hell/Launch Local Valkyrie Armor Preview.cmd retargeted to open cleaner original-FBX viewer. PASS headless scene startup exit0 and real NVIDIA GTX1080Ti Godot OpenGL screenshot at G:/ChatGPT Projects/Forests of Hell/Leather Armor Extraction Review/Original FBX Disconnected Pieces/godot_original_fbx_capture.png exit0. Earlier projection trial preserved separately; no gameplay equipment/character rig integration, no animations, no version bump/build/release. Next fit the original UV preserving armor islands to user supplied female rig on backups, test walk/run/combat and equipment, and confirm quality before release. Source textures not compressed/downscaled, not added to standard content pipeline.

## 2026-12-04 — Female Valkyrie armor fitted preview: local review, not approved
User requested the eight source-textured armor islands be fitted to the supplied female character skeleton with an opportunity to see the result before any decision about usability. Isolated Blender workflow G:/ChatGPT Projects/Forests of Hell/Leather Armor Extraction Review/fit_original_uv_female_rig.py imported original intact C:/Users/thebl/Downloads/Female Topology Quad.glb (28 supplied named bones, Walking and Running animations) and the original-UV disconnected leather armor GLB (8 preserved mesh islands), proportionally aligned on derivative meshes, then transferred nearest base female skinning weights. No new skeleton, no omitted supplied bones, no source changes. Every armor vertex received nonzero weight; candidate has notable clipping including boots over bare feet, and torso/upper leg gaps. Full materials retain original high-quality source PBR images; no source texture downscale or compression. Blender source candidate and rest/side/rear, Walking and Running review PNGs: G:/ChatGPT Projects/Forests of Hell/Leather Armor Extraction Review/Female Original UV Armor Fitting Review; quality report candidate_quality_report.json. Local-only GLB res://assets/armor_preview_local/valkyrie_female_rig_fit_trial.glb (17,384,276 bytes) validated structurally with all 28 original joints, 8 armor meshes plus original skinned body and both supplied Walking/Running animations. Godot 4.5.1 editor import passed exit0, headless isolated preview res://tests/valkyrie_female_equipped_review.tscn passed exit0, and actual GTX1080Ti/OpenGL 1280x720 GPU screenshot passed exit0: G:/ChatGPT Projects/Forests of Hell/Leather Armor Extraction Review/Female Original UV Armor Fitting Review/godot_female_equipped_capture.png. The local launcher G:/ChatGPT Projects/Forests of Hell/Launch Local Valkyrie Armor Preview.cmd now opens the fitted review viewer with body/helmet/bracers/boots group visibility and Rest/Walking/Running and camera controls. This is a STATIC REVIEW of rigged armor not an equipped gameplay item: no inventory integration, no save changes, no animation quality signoff, no user usability approval, no commit/build/release. Do not treat passing load/render and two existing animation previews as gameplay compatibility acceptance. Next user visual review and prioritized corrections, particularly boot geometry vs exposed toes and armor-body clipping.

## 2026-12-04 — Armor Fitting Room update
Approved permanent character-creator-like developer fitting UI, not a change to 2014 5e game mechanics.
2026-12-04 — Armor Fitting Room LOCAL TEST READY; REVIEW PENDING. Created godot/armor_fitting_room.gd and armor_fitting_room.tscn, using the existing female Valkyrie skinned preview GLB with all eight armor meshes and original complete 28-bone rig. UI supports independent XYZ positions, XYZ rotations and XYZ scaling with sliders and exact numeric fields, optional paired-piece mirroring, single-piece visibility, body toggle, Rest/Walking/Running playback, timeline, camera orbit/pan/zoom, Reset Piece/All, and validated JSON Save Fitting/Load Saved. Dedicated launch path G:/ChatGPT Projects/Forests of Hell/Launch Armor Fitting Room.cmd; old Valkyrie launcher points here too. Review save: G:/ChatGPT Projects/Forests of Hell/Leather Armor Extraction Review/Female Original UV Armor Fitting Review/armor_fit_adjustments.json; schema includes all 28 original bone names and eight sets of 9-axis offsets, approval_state review_only. Test evidence: armor_fitting_room_local_smoke.gd pass exit0 (independent editing, mirror, resetting, both user:// and absolute JSON save-load); 1280x720 + 1600x900 real GTX1080Ti OpenGL screenshots pass; helmet moved while Walking GPU screenshot pass; legacy weapon fitting room and fitting presets regression pass (presets test emits inherited shutdown RID warnings). Original user skeleton files, bone maps, texture PNGs, animation clips and game saves remain unchanged; no gameplay equipment integrated, no user fit approval, no release/version bump or commit. The reusable tool currently registers only one Valkyrie source outfit. Known visual fitting issues include toes visible under boots and thigh/torso clipping; slider offsets alone may not fix all weight/mesh errors. User review required before production integration.


## 2026-12-05 — Approved publishing checkpoint before direction reset
User authorizes shipping the locally tested PC interface and combat work before beginning the new character-selector strategy. Preserve the current character creator and gameplay in this checkpoint release (do not delete yet). Future redesign planning: replace the creator with a predefined-character selector; locked weapon specialization with separately attached/upgradable weapons and integrated outfit meshes is a proposed approach, not implemented. Game title Forests of Hell remains a placeholder. No story, roster or character selection mechanics finalized.

### 2026-12-05 publication recovery before character selector planning
Source v0.3.278 build 299 was pushed and full Godot CI passed; content pack export failed solely at project default-feature fingerprint compatibility. Repair only the exact Godot 4.5 default equivalence, add regression proof for changed features, and re-run full signed release workflow. Preserve prior source snapshot, gameplay, user assets and independent local armor review, then resume character-selector narrative planning after publication verified.

### 2026-12-05 — Publish milestone v0.3.278 finished
Stable checkpoint v0.3.278 build299 verified on GitHub Actions 47544511561 and release tag targeting 4e32a39. Current PC HUD, 12-slot inventory, action panel, Cleric trial Sacred Flame, corpse loot and pause UI retained with original character creator intact. Content fingerprint repaired and all unchanged packs retain previous URLs and hashes, avoiding repeated multi-GB downloads. Next work Planning Mode for selectable predefined characters and plot, then separately implement agreed redesign. No physical device acceptance yet.
