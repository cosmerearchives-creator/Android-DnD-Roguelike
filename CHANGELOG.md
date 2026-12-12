## v0.3.280 — 2026-12-06 — Restored hub gameplay, six-origin onboarding, and unified Actions UI

- Publish the simplified main menu, persistent loading transitions, six-character origin selector, playable Gnome and Unknown Shifter creation handoffs, and the original perspective gameplay controller/HUD/camera in the hub.
- Add the first authored hub with the 6m blacksmith shelter, dirt foundation, Minotaur smith, looping complete hammer animation, merchant house, fenced three-cow pasture and hay wagon. Preserve user-supplied original rigs, bone maps, animations, source models and full-resolution material maps.
- Connect the Gnome staff equipment and character-specific inventory preview; retain the original playable equipment/save systems.
- Make eligible level-one Wizard/Cleric spells and cantrips automatically available without preparation or mandatory selection. Keep spell creator screens informational; remove the selected-cantrip/spell summary.
- Add universal gold action icons, distinct class/race/spell artwork, inline damage-type icons, vertically scrollable Actions, spell descriptions/details, and a readable translucent origin-step backdrop. Share the same grass material between origin clearing and hub.
- Local Godot 4.5.1 verification: combined gameplay/UI test, full Gnome and Shifter menu→creation→hub→menu→saved-hub flows, hub smoke, and editor import/parse all pass. Windows full package was previously built and launched locally. See `docs/approved-combined-local-update-2026-12-06.md` and `HANDOFF.md`.
- Remaining verification: GitHub CI/release artifacts and update manifests; physical Android/touch QA; prolonged manual PC play; exact hammer-head/anvil alignment over the full swing; live spell effects that remain informational/disabled. Do not represent these as verified by this release candidate.
# Consolidated change log (non-destructive index)

## Unreleased — 2026-12-12 — Archer rescue, sounds, starting over

- Footsteps: the player's steps follow the walk and run animations and change with the ground (grass, stone, water); running is louder and sneaking quieter. Creatures within about 14 m have their own steps (ogres thud, beetles skitter, skeletons click, twig blights creak).
- Each creature type makes its own sound the moment it notices you: kobold, goblin, hobgoblin, both ogres, skeleton, fire beetle, twig blight, wolf and hostile adventurer. It sounds again only after losing you. Magical silence mutes it.
- A wounded archer lies at a random dry spot in the first half of Old Sewers level 1. A character with the Medicine skill can treat him; he then follows, fights with his bow and can be attacked. Bring him out alive and he stays in town to talk to. If he dies, or you die or leave without him, he is there again next time.
- All six origins and the archer now stand in the supplied Idle 4 animation.
- The first switch to an unplayed character asks whether to use the default level 1 character or customize them. Customizing opens the character screen with only that character.
- Leveling up opens the same screen for that character and replaces the old subclass and spell windows. It opens the first time a character reaches each level.
- Vae can take the current character back to level 1 creation. Experience, items and Essence stay.
- Main menu: Continue (when there is a saved game) and New Game. New Game clears all progress after asking, keeps settings, and copies the old game to `previous_games` in the save folder.
- Fixed: creating a second character emptied the party's shared inventory. A level-up choice was skipped when another window was open at that moment.
- `docs/ANIMATIONS.md` lists every animation, who uses it and for what; `godot/tools/list_animations.gd` rebuilds it.

## Unreleased — 2026-12-12 — Character choices

- Character creation: each origin shows two class places. The Unknown Shifter can be a Monk or a Fighter; every other second class shows as "Coming soon". Race, subrace, background, skills and weapon type stay tied to the origin. Steps now run Origin, Race, Subrace, Class, Features, Background, Abilities, Cantrips, Spells, because the number of prepared spells depends on ability scores. Non-casters skip the last two.
- Spells follow the 2014 limits: cantrips known, the Wizard's spellbook (6 at level 1, +2 per level), and prepared spells each day. Eldritch Knights and Arcane Tricksters know three spells, at least two from their favoured schools. Racial, domain, oath and specialist spells are free. Costs still use mana, not spell slots. Characters made before this update are asked to choose on arrival.
- Prepared spells change after a long rest, or at any time in the hub. A popup offers new choices on level up.
- 34 more spells can be cast, including Charm Person, Heroism, the Paladin smites, Mirror Image, Darkness, Silence, Suggestion, Phantasmal Force and Rope Trick, each with its own icon. 36 spells within reach by level 3 remain unbuilt because they need an event, a system or a model.
- Racial traits: the Fallen Aasimar's Necrotic Shroud and the Tiefling's once-a-day Hellish Rebuke open at level 3.
- Shifter Fighter: d10 hit die, Second Wind, shifting and the bite, with the Unarmed Fighting style (Tasha's) or Defense. House rule: each origin holds only the weapon type its model has, and the Shifter has none yet, so it fights bare-handed.
- Fixed: Misty Step, Shatter, Web, Flaming Sphere, Minor Illusion and the conjured crate appeared behind the character instead of in front. Monk timed ki effects never ran down. Features gained on level up were missing until the next area loaded. Unarmed strikes for non-Monks now deal 1 + Strength as the 2014 rules say (they dealt 1d6 + 2).

## Unreleased — 2026-12-12 — Combat sound effects

- Every damage type now has one cast sound and one hit sound, shared by every spell and attack of that type: fire, lightning, cold, acid, poison, necrotic, radiant, psychic, force, thunder, slashing, piercing and bludgeoning, plus a generic arcane sound for spells with no damage type. Healing spells share a chime and bows have a shot sound.
- Hit or miss is audible: a weapon miss clinks, a spell that misses fizzles, a spell the creature resists makes a dull thud, a critical hit adds a bright sting and a kill adds a low thump. Creatures that miss you whoosh, and their hits sound by type.
- The sounds are generated in code (no new audio files), so they are placeholders you can judge and retune. Spells cast from the second-level and oath lists use the same sounds. Not covered yet: cannon shots, Monk ki attacks (their hits do sound by type), footsteps and ambient sound.

## Unreleased — 2026-12-12 — More level 3 spells

- Wizard (level 3, 2 mana each, Intelligence): Hold Person (humanoids, paralyzed for a minute, repeat saves, concentration), Misty Step (bonus action, 30 ft), Shatter (3d8 thunder, 10 ft, Constitution save), Invisibility (ends when you attack or cast, concentration) and Web (restrains, concentration). Not built: Mirror Image, Blindness/Deafness, Acid Arrow and the rest.
- Cleric (level 3, 2 mana each): Hold Person, Lesser Restoration (one of blinded, deafened, paralyzed or poisoned) and Aid (+5 maximum and current HP). The game only has the Light and War domains, so there are no other domain spells to add. Not built: Silence, Prayer of Healing, Blindness/Deafness.
- Paladin oath spells (1 mana): Ancients get Ensnaring Strike (the weapon hit may restrain; the per-round thorn damage is not built). Vengeance gets Hunter's Mark (+1d6 on weapon hits against the marked creature) and Bane. Oathbreaker gets Hellish Rebuke (a toggle: when hit, the reaction and 1 mana scorch the attacker for 2d10, Dexterity save for half) and Inflict Wounds. Devotion gets Sanctuary and Protection from Evil and Good. Speak with Animals and Crown of Madness are not built.
- The Artificer's cannon test now also checks that a creature walks over to attack a companion.

## Unreleased — 2026-12-12 — Artificer companions

- The Eldritch Cannon (5 x level HP, AC 18) and Steel Defender (2 + Intelligence + 5 x level HP, AC 15) can now be attacked. A hostile creature that already noticed you and finds one nearer than you fights it (in reach, or in thrown range for throwers) until it is destroyed, then comes back for you. Each shows its HP above it.
- Not built: repairing a companion, the Steel Defender's Deflect Attack, and enemies' projectile arrows flying at a companion (thrown attacks on a companion hit instantly).

## Unreleased — 2026-12-12 — Wizard schools, second pass

- Conjuration: Minor Conjuration conjures a three-foot crate for an hour that blocks movement and sight (cover). One at a time.
- Illusion: Minor Illusion exists now (it was listed but not castable): Sound, Image, and for the School of Illusion both together. Creatures within 30 ft that hear it, or within 60 ft that can see it, go to investigate the spot. The Forest Gnome gets the single-sense versions.
- Evocation: Sculpt Spells spares creatures you have charmed from your area evocation spells (Burning Hands, Thunderwave).
- Transmutation: still no effect (Minor Alchemy needs materials to change). Left unbuilt on purpose.
- Wizards at level 3 now have Scorching Ray and Flaming Sphere (2 mana each, with Intelligence) from the Cleric's spell code.
- The Arcane Ward and the Portent dice now reset on a long rest.

## Unreleased — 2026-12-12 — Rogue archetypes

- A level 3 Rogue now picks a Roguish Archetype in a popup (the Sea Elf origin stays the Assassin). Assassinate is now only for Assassins.
- Thief: Second-Story Work, a longer running jump (about 15% per Dexterity modifier). Fast Hands is not built because using an item costs no action in this game, and there is no climbing.
- Arcane Trickster: Intelligence casting with 2 mana, Minor Illusion, Fire Bolt, Sleep, Shield and Magic Missile (the rules want two enchantment or illusion spells; only Sleep is live). Mage Hand Legerdemain is not built.

## Unreleased — 2026-12-12 — Fighter levels 2-3

- Level 2: Action Surge (one extra action, back after a short or long rest).
- Level 3: a popup picks the Martial Archetype. Champion: Improved Critical (weapon attacks crit on 19-20). Battle Master: four d8 superiority dice (short rest) for Trip Attack, Menacing Attack, Pushing Attack, Precision Attack and Parry, at save DC 8 + proficiency + the better of Strength or Dexterity. All five are known (the rules give three) and the other maneuvers are not built. Eldritch Knight: Intelligence casting with 2 mana, Fire Bolt, Shocking Grasp, Shield, Magic Missile, Burning Hands, Thunderwave and Mage Armor; Weapon Bond is not built.
- Fix: Second Wind now heals 1d10 + fighter level (it was +1 at any level).

## Unreleased — 2026-12-12 — Artificer levels 2-3

- Level 2, Infuse Item: up to two infusions at once, toggled from the actions list and saved. Enhanced Weapon (+1 to hit and damage), Enhanced Defense (+1 AC) and Repeating Shot (+1 on ranged weapons). Mind Sharpener and the other infusions are not built, and infusions are not tied to a particular item.
- Level 3: a popup picks the Specialist (the Sea Elf origin is the Artillerist). Artificer mana is 3 at level 3.
- Alchemist: Experimental Elixir, one per long rest (or 1 mana). Healing (2d4 + Intelligence), Swiftness (+10 ft, an hour), Resilience (+1 AC, ten minutes) or Boldness (+1d4 to attack rolls, a minute). Flight and Transformation are not built, so only four results come up. Always has Healing Word and Ray of Sickness.
- Artillerist: Eldritch Cannon, one per long rest (or 1 mana): Flamethrower, Force Ballista or Protector, fired with a bonus action. Always has Shield and Thunderwave.
- Battle Smith: Steel Defender, one per long rest (or 1 mana). It follows you and rends the nearest enemy every round. Always has Shield. Battle Ready and Deflect Attack are not built.
- The cannon and the defender now take hits (see the Artificer companions entry).

## Unreleased — 2026-12-12 — Paladin and Cleric level 3

- Paladin level 3: Channel Divinity (one use per short or long rest) and a Sacred Oath, picked in a popup (the Fallen Aasimar is the Oathbreaker). Devotion: Sacred Weapon (+Charisma to weapon attack rolls for a minute) and Turn the Unholy. Ancients: Nature's Wrath (restrains for six seconds) and Turn the Faithless. Vengeance: Abjure Enemy and Vow of Enmity (advantage against one creature). Oathbreaker: Control Undead (charms an undead creature for an hour, no level cap yet) and Dreadful Aspect (every creature within 30 ft). Frightened creatures flee for a minute and damage ends it.
- Not built: Divine Health (the game has no disease), oath spells that are not live yet (Ensnaring Strike, Hunter's Mark, Hellish Rebuke and others), Control Undead's 'ally' control and Abjure Enemy's disadvantage for undead.
- Cleric level 3: second-level spells at 2 mana each. Light Domain gets Scorching Ray (three 2d6 fire rays) and Flaming Sphere (concentration, burns neighbours every round, bonus action to ram). Every Cleric gets Spiritual Weapon (1d8 + Wisdom force, bonus action strikes for a minute). Other domains' own second-level spells and the rest of the Cleric list are not built.
- Fix: Grim Harvest now reads the target's creature type before the spell kills it.

## Unreleased — 2026-12-12 — Wizard schools

- A level 2 Wizard now chooses one of the eight 2014 arcane traditions in a popup (saved per character). Level 3 adds one more mana, as before; second-level spells are still not live.
- Abjuration: Arcane Ward (2 x level + Intelligence HP) appears when you cast a leveled abjuration spell, soaks damage before your hit points, and mends by twice a later abjuration spell's level. It resets when the area reloads, not on a long rest.
- Divination: Portent. Two d20 are foretold after each long rest; the Portent action spends the best one on your next attack roll. It does not yet replace saves, ability checks or enemy rolls.
- Enchantment: Hypnotic Gaze. A creature within 5 ft that fails a Wisdom save is charmed and incapacitated for six seconds; damage ends it.
- Necromancy: Grim Harvest heals twice the spell's level (three times for necromancy spells) when a leveled spell kills a creature that is not undead. Only spells cast through the main spell path count.
- Conjuration, Evocation, Illusion and Transmutation can be chosen, but their level 2 features have nothing to act on yet (no conjured objects, no allies, every cantrip already known, no materials), so they do nothing in play.

## Unreleased — 2026-12-12 — Monk traditions

- A level 3 Monk now chooses a Monastic Tradition in a popup (and a Four Elements monk then picks one elemental discipline). The choice is saved per character. Open Hand Technique is now only for the Way of the Open Hand; Deflect Missiles stays for every Monk.
- Way of Shadow: Shadow Arts for 2 ki each, Darkvision (60 ft) or Pass without Trace (+10 Stealth), for one hour. Darkness and Silence are not built because the game has no magical darkness or silence yet, and Minor Illusion is not added.
- Way of the Four Elements: one discipline. Fangs of the Fire Snake (1 ki, +1d10 fire on unarmed strikes for six seconds, without the extra reach), Fist of Four Thunders (2 ki, 2d8 thunder in 15 ft, Constitution save, 10 ft push) or Water Whip (2 ki, 3d10 within 30 ft, Dexterity save, pull and prone). Elemental Attunement and the other disciplines are not built.

## Unreleased — 2026-12-12 — Monk levels 2-3

- Monk level 2: Ki (as many points as your level, back after a short or long rest). Flurry of Blows (bonus, 1 ki, two unarmed strikes after your attack), Patient Defense (bonus Dodge) and Step of the Wind (bonus Dash or Disengage). Unarmored Movement: +10 ft speed with no armor or shield. The Martial Arts bonus strike now uses your level's die.
- Level 3, Way of the Open Hand: Open Hand Technique on Flurry of Blows hits. The first blow can knock the target prone (Dexterity save), the second can push it 15 ft (Strength save), at your ki save DC (8 + proficiency + Wisdom). Deflect Missiles: your reaction cuts an arrow or boulder hit by 1d10 + Dexterity + level. Catching the missile and throwing it back, and the third option (no reactions), are not built yet. The other Monk ways (Shadow, Four Elements) are not built.

## Unreleased — 2026-12-12 — Level 3 groundwork and Rogue levels 2-3

- Experience is now half the Monster Manual amount (rounded up) and the level cap is 3 (300 and 900 XP). Mana: full casters 2/3/4, Paladin 2 then 3.
- Rogue level 2: Cunning Action as three bonus actions (Dash, Disengage, Hide). Level 3: Sneak Attack becomes 2d6 (one more die every two levels).
- Assassin (level 3): Assassinate. Against a creature that has not noticed you, you attack with advantage and any hit is a critical hit. Real-time adaptation of "has not taken a turn / is surprised". The disguise and poisoner's kit proficiencies are not added because those kits do not exist yet.

## Unreleased — 2026-12-12 — Graveyard, Skeleton Archers and three new origin models

- New section: The Graveyard (10 levels planned, level 1 Restless Grounds built, Medium difficulty). A walled churchyard with a gate, plaza and angel statue, a stream with two stone bridges, a chapel, two mausoleums, a cave, open graves and tombstones. Height is terrain only. It is on the Bounty Board with the Forest (Easy) and the Old Sewers (Medium).
- Five Skeleton Archers stand in random places on every visit. 2014 Skeleton stats (AC 13, 13 HP) with a shortbow (+4, 80/320 ft, 1d6+2): they shoot arrows from range and draw a shortsword up close. They are undead, so Turn Undead works on them. Vulnerability to bludgeoning is not modelled yet.
- New models: Sea Elf Rogue (bow in the model), Sea Elf Artificer (cannon in the model) and Shifter, each with the original character's own clips moved onto the new rig (`tools/bake_origin_v2.gd`). The Rogue and Artificer no longer mount a second weapon.
- Release note: the new model files and the Skeleton Archer must be recorded in `scripts/release_asset_provenance_v285.json` before the next release.

## Unreleased — 2026-12-12 — Cleric level 2

- Clerics get Channel Divinity at level 2: one use, restored by a short or long rest.
- Turn Undead (action, 30 ft): each undead makes a Wisdom save against your spell save DC. A failure turns it for 1 minute or until it takes damage; it flees at normal speed, cannot attack and takes no reactions.
- Light Domain also gets Radiance of the Dawn (action, 30 ft): every hostile creature you can see takes 2d10 + cleric level radiant damage (one roll), half on a successful Wisdom save. Magical darkness is not dispelled yet because no such effect exists.
- Level 2 mana (3) and the domain spells were already in place. Spell slots are still not used.

## Unreleased — 2026-12-12 — Tiefling Cleric shield

- The shield is skinned to her left forearm, so animated arm swings flung it across her body. Her left arm now keeps its rest pose (shield upright at her side) in idle, walk, run and attack clips; the rest of her body still animates.

## Unreleased — 2026-12-12 — New Aasimar Paladin and Tiefling Cleric models

- The Aasimar Paladin uses the newly supplied model (52 bones, sword in the mesh) with the same clips as before, retargeted onto its skeleton. The first custom model stays on disk, unused.
- The Tiefling Cleric uses the replacement model (56 bones, with a tail, mace and shield in the mesh); walk, run, attack and idle clips are retargeted onto it. Its tail is not animated yet. The old Sunforged Scepter and Aegis props are no longer mounted on it, since the model carries its own gear.
- Bake tool: `godot/tools/bake_tiefling_cleric.gd`. The new skeleton archer model was received and is stored outside the project until the graveyard section is planned.

## Unreleased — 2026-12-12 — Random sewer floor 2, LAN test builds

- Sewer floor 2 is now filled at random each visit: five kobold groups (4–6 each) and three groups led by a hobgoblin (with 2–3 kobolds), placed on open floor away from the entrance and the drain.
- New `scripts/lan_build.ps1` builds a production-signed Android test APK and serves it to a phone on the same network; nothing is published.

## Unreleased — 2026-12-12 — The Forest section

- New section structure: the Bounty Board now lists The Forest and The Old Sewers, each planned as 10 levels (Forest level 1 and Sewers levels 1–2 are built). The goblin bounty is no longer on the board or the portal pedestal.
- Forest level 1, Goblin Hollow, is built from the concept map: a camp and tent with the way out, a cave to the north-west, trails, a river valley with waterfalls and three bridges, stair ramps between raised plateaus, and ruins with a stone circle on the highest ground. Eight goblins are scattered about; the ruins hold two.
- High ground and low ground exist as real terrain (low river bed up to the 3 m ruins plateau). No combat bonus for height has been added yet; that needs a rule decision.

## Unreleased — 2026-12-12 — Experience cut, twin kobolds, visible rolls

- Everything gives a tenth of its experience, rounded up (a kobold gives 3, a goblin 5, a hobgoblin 10, an ogre 45).
- The first sewer floor now holds twice the kobolds (28, plus the hobgoblin).
- Combat notices show the d20 behind each attack, such as "Kobold Claws: -3 HP (rolled 14+4=18 vs AC 16)" and "Miss: Kobold (AC 13, rolled 7+4=11)". Attacks and spells were already decided by the roll at the moment of the button press, never by a hitbox; a test now checks that moving away afterwards changes nothing.

## Unreleased — 2026-12-11 — PC controls, cooldown plates, Paladin level 2

- PC: Shift spends the Dash action (double speed for six seconds); Shift+C still crouches. Alt + left click runs your secondary action (a bonus action by default; hold Alt and press a number to set it). Moving against the direction you are looking, such as backing away from a locked target, is half speed.
- The action and bonus action plates grey out while spent and fill back in with a countdown.
- Paladin level 2: Great Weapon Fighting, spellcasting from the mana pool (2 mana; Bless, Command, Cure Wounds, Detect Magic, Divine Favor, Protection from Evil and Good, Shield of Faith) and a Divine Smite toggle (1 mana, 2d8 radiant, +1d8 against undead or fiends, doubled on a critical hit).

## Unreleased — 2026-12-10 — Touch handling on the Actions screen

- Phones: the inventory's Actions page looks the same as desktop, but the icon grid now scrolls with a finger swipe, tap areas fill the gaps between icons, and hover tooltips no longer appear.
- The action icon at the bottom of the inventory now changes as soon as a different action is picked.

## Unreleased — 2026-12-10 — Phone combat controls, generated cottage

- Tactical Strike on phones: drag to look around and turn without moving; tap to pick a target. Hint, Cancel and STRIKE no longer overlap other readouts.
- Phones: the action icon above the health bar (now labelled CHANGE) opens a large named action picker. One tap switches; attacks are listed first.
- Acid Splash casts immediately at the current target, and also hits the nearest second creature within 5 feet of it. Magic Missile from the phone attack button sends all darts at the current target.
- Hub portal, pedestal and bounty board moved back off the dirt path.
- The house at the end of the path is now a cottage generated in code (`generated_house.gd`). The supplied `house.glb` is kept unchanged.

## Unreleased — 2026-12-10 — No more unnecessary content-pack downloads

- v0.3.308 and v0.3.309 each re-published the ~400 MB character pack although no art changed: one extracted texture was not rewritten during the v0.3.308 build.
- Releases now reuse a matching pack from any recent release, and stop if a pack looks changed while no model, texture or import setting was edited.

## Unreleased — 2026-12-10 — Phone inventory close button; hub portal facing

- Vae has a new relaxed standing idle in the hub and cutscenes (`vae_idle.gd`, generated on her own rig), replacing the crouched stance borrowed from the Shifter.
- Phones had no way to leave the inventory: added a × button, and the FPS box hides while the inventory is open.
- Turned the hub portal, its pedestal and the bounty board to face the other way; the return landing spot moved to the new front. Standing between Vaelith and the pedestal now picks whichever is closer.

## Unreleased — 2026-12-10 — Phone Actions page; streaming stutter fixes

- Phones: the inventory's Actions / Bonus Actions page now lists the hero's unlocked actions (it was filled only on PC). Choosing an action makes it the attack button's action. Spells auto-target like PC Instant mode; weapon attacks are unchanged. New test `tests/mobile_actions_page_smoke_cli.gd`.
- Eclipsed Wilds: each new terrain sector was built in one frame on the main thread (about 350 ms on a desktop PC, longer on phones), which caused the periodic freezes while walking. The terrain, tree, rock and grass data is now computed on worker threads; the main thread only creates the nodes, about 7 ms per sector in the same measurement. Placement is unchanged: names, instance counts, terrain heights and obstacles match across all 81 resident sectors.
- Phone hub: the blacksmith and merchant groups load their files on a background thread once wanted, then enter the scene, instead of freezing while reading from storage. They still load 8 m beyond the view distance, and the one-heavy-group memory limit is unchanged (memory at the end of the streaming test is the same 396 MB). Streaming tests now wait for the background load.
- Unverified: frame pacing on a physical phone.

## Unreleased — 2026-12-10 — Generated training dummy; distinct Gnome spell effects

- Hub training dummy: replaced with a generated padded dummy (stone footing, oak post, canvas torso with rope lashings and a red target face, crossbar arms with padded fists, strapped head). On a hit it flashes, wobbles away from the attacker and sheds straw. Collision, hit counting and damage numbers are unchanged. The supplied `straw_training_dummy.glb` stays in `assets/hub_v1` as an untouched backup.
- Spell effects: all 27 Forest Gnome Wizard spells (10 cantrips and 17 first-level spells) now have their own look, in the new `godot/spell_signature_vfx.gd`. Examples: a flaming comet with embers for Fire Bolt, a lobbed glob and puddle for Acid Splash, a ghostly grasping hand for Chill Touch, three curving darts for Magic Missile, a frost beam and ring for Ray of Frost, a fan of flame tongues for Burning Hands, a cube shockwave for Thunderwave, drifting motes for Sleep, a glossy slick for Grease, orbiting blades for Blade Ward, hex plates for Mage Armor, a bubble and rim for Shield, a rune circle for Protection from Evil and Good, footprints for Longstrider, rising rings for Jump, and a sonar ring with an eye for Detect Magic. Area spells keep their footprint outline. Cleric and other spells keep the previous effects.
- Visuals only: no spell rules, damage, ranges or timings changed. Every effect still ends within 0.75 s.

## Unreleased — 2026-12-10 — Generated hub portal, pedestal and bounty board; rock detail

- Hub: replace the supplied portal altar and bounty board GLBs with generated Eclipsed Wilds style versions (stone plinth, basalt pillars, bronze ring). The GLBs stay in `assets/hub_v1` as untouched backups. Vae moves 0.7 m west, clear of the wider base.
- The portal has OFF (dormant runes, no swirl) and ON (glowing runes, swirl membrane, light) states. A matching pedestal beside it opens the destination picker (Goblin Bounty once accepted, or Eclipsed Wilds). Choosing one lights the portal. Accepting a bounty no longer lights it.
- Travel happens only when the player walks through the ring between the pillars, not when they step onto the platform. The hub platform is walkable in two steps under the 0.305 m step-up limit. The landing point moves in front of the platform.
- Eclipsed Wilds: the return portal gets the same pedestal, and walking through it returns to the hub, replacing the on-platform "Return Through Portal" button. The "Return to Hub" corner button stays.
- Eclipsed Wilds: remove the white runic crystal spikes (and their colliders) without moving any rock. The procedural basalt shader adds grain, banding, fine cracks, moss on upward faces, lichen and lighting relief, with fine detail fading out at distance.

## v0.3.304 candidate — 2026-12-10 — Eclipsed Wilds tree/rock collision; Duskbound rollback

- Trees, rocks and crystals in Eclipsed Wilds now block movement. Trunks use capsules (about 1 m-high radius ×0.92, up to 4 m tall; canopies never collide). Rocks and crystals use convex hulls baked per instance, inset 6 cm. Stones under 0.5 m are walked through. Colliders exist only in the 3×3 sectors around the player (~1,060 shapes) and are built one sector per frame while travelling. Phone near/far tree LODs share the same trunk sizes, so colliders match on both platforms.
- New physics layer 3 (value 4) holds this scenery. The player, enemies and bounty goblins collide with it. Line-of-sight, light-occlusion and corpse-trace rays exclude it, so sight, light and spell cover are unchanged (no new cover rules).
- Enemies that walk head-on into scenery step around it for 0.7 s at 70°. This is not pathfinding, so dense clusters can still trap an enemy.
- Unknown Aasimar returns to its source model and the Voidreaver greatsword. The v0.3.299 Duskbound visual, Oathblade, generator and tests were removed.
- Tests: new `tests/scenery_collision_smoke_cli.gd`. Physical Android feel and FPS are unverified.




## Android optimization (2026-12-09; candidate after v0.3.297)

- Applied the supplied `0001-Mobile-perf-phone-forest-shadows-off-on-low-presets-.patch` through `git am`; re-staged its exact changes so the mandatory one-take publisher could make the final release commit from synchronized `main`. Windows Git long-path handling was enabled locally to accommodate the generated companion `.import` filenames. In Eclipsed Wilds, Android phones disable directional sun shadows on lower-quality presets; only Balanced and Quality keep them, limited to 24 m. PC shadows remain at 42 m.
- Explicit one-task-only permission: create Android-only downsized texture companion files under `godot/mobile_textures/` using the existing export plug-in and manifest. Dry run identified 329 oversized textures: approximately 1,357 MB of original source images and 196 MB of generated mobile copies. 1024 px cap for weapons/appearance; 2048 px otherwise. Neither meshes nor original textures were changed.
- Godot generated companion `.import` files; aligned mobile import parameters with originals (304 initial mismatches corrected across 375 manifest-linked asset images). Added a targeted `.gitignore` exception so new Android `.import` settings can be versioned and reproduced.
- Verified unchanged original asset bytes/import settings against the previously recorded provenance. Updating the approved provenance record for the new mobile companions does not waive checks; the asset scope and provenance gates remain active.
- Decision: no mesh, rig, skeleton, bone-map, animation or Windows texture modifications; large GLBs remain future work pending separate authorization. Physical Android FPS, gameplay smoothness and visual-quality gates are **implemented/unverified**, not passed. APK-size measurement is determined by signed build comparison, not source PNG/JPG sizes.


## v0.3.279 â€” 2026-12-06 â€” Six-character origin onboarding, Unknown Sea Elf and playable creator handoff

- Introduce a full-screen grass origin-selection scene with six original source models, seated around five user-supplied stone benches, three-column character portraits, and shared black/gold creation UI. The sixth model is the newly supplied Sapphire Tide Enchantress, labeled **Unknown Sea Elf**; keep all 28 supplied bones, walking/running clips, three embedded PNG textures and original GLB unchanged, with audited rest-pose-aware sitting/standing/idle retargeting.
- Select a character to camera-focus on its assigned bench; play original sit-to-stand transition, snap at 75% of the clip onto grass directly in front of that character's own bench, retain original yaw, and lock position for the rest of onboarding. Returning to another origin snaps the previous back to its seat with the original stand-to-sit transition. No model is moved to the center stage.
- Forest Gnome Wizard onboarding: race/subrace, class, select three Wizard cantrips and six spells from original icon grid, fixed Hermit background with Elvish and 5 GP/no equipment, and adjustable 27-point-buy scores. Add one-time handoff into the existing save-capable Creator Workshop so selections, skills and background gold persist and players may enter the world. Other origins, including Unknown Sea Elf, transfer their selected race to the existing creator (Sea Elf is Elf â†’ Sea Elf); classes/stats remain user-selectable there. Keep the classic creator accessible.
- Preserve original assets, full-resolution PBR inputs, full bone maps, existing gameplay, save-system generation and updater architecture. The new origin preview model is **not yet** automatically installed as the equipped in-world playable rig. External mobile device/animation+equipment quality validation remains open; some seated characters overlap bench edges in close-up.
- Local Godot 4.5.1: six-source-model and 5-bench seat audits, full 75%-hop/selection/stale callback tests, Gnome save-file smoke in isolated APPDATA and Unknown Sea Elf creator handoff pass, GL-compatible visual captures inspected. Signed APK, Windows ZIP and update-manifest publication pending the v0.3.279 CI run.

## v0.3.270 - 2026-12-03 - Skin-tone consistency, early mute state, and creator fitting save

- Apply palette-selected skin colors to all original textured quad race bodies and head materials (including Goblin, Hobgoblin, Goliath and Human), preserving imported PBR texture, eye/lip detail, source rigs and clothing pixels through masked shader overlays.
- Initialize the saved master-bus mute preference before menu/world music starts; add persistent Sound ON/MUTED toggles to the main menu and game HUD with immediate visual state feedback.
- Add Save Attachment Points to the creator for head, hair, beard and ear transforms, scales and gender-specific profile storage; no source GLBs or bone positions are altered.
- Add new automated regression checks for 24 skin combinations, persisted master mute and creator attachment settings.

## v0.3.245 â€” 2026-11-30 â€” Master race heads, selective fur, death motion and CI fix
- Integrated 12 male/female head families using 23 new static GLBs and the previously fitted female Goblin head; valid family selected by race and gender, dedicated Sea Elf GLBs, optional Human/Elf Half-Elf and three Shifter families. The existing humanoid skeleton and original bone mapping remain unchanged.
- Automatically apply race-specific fur only to Shifters, Bugbears and Firbolgs. Each Shifter's fur colors match its selected Lupine, Ursine or Feline head family. Hair setup left untouched. NPCs now randomly select male/female compatible body rigs.
- Extracted the supplied falling_down motion into an animation-only 268KB GLB without source character art and retargeted the 66-bone motion to the existing 66/82-bone skeletons for player/hostile death.
- Optimized the anomalous 1.24-million-triangle female Gith source to a 3,000-triangle runtime copy; original source unmodified. No texture compression.
- Corrected v0.3.244's failed CI vegetation assertion: it now distinguishes 1,666 authored vegetation placements from fewer instances rendered on Performance/Balanced phone presets. Gameplay density and original source data stay unchanged.
- Added head asset integrity and race/fur/death smoke gates to the dual-platform release workflow; see `docs/race-heads-death-v0.3.245.md` for QA and limitations.


## v0.3.191 â€” six imported terrain types and tavern hall (2026-11-27)
- Added grass, dirt, leaves, moss, mud and rocky soil on exactly 1.524m ground cells. 530 placed tiles are drawn through six MultiMesh batches near the starting area and tavern approach; the existing continuous collidable grass ground remains underneath and beyond this initial region.
- Kept five imported ground GLBs and the open-roof tavern room byte-for-byte unchanged. Replaced only the impractical 1.9-million-vertex grass-source geometry with a four-vertex ground plane using all original 2048px embedded PBR maps, with source untouched. Imported original full-resolution PBR companions for all six terrain types and the tavern.
- Added a darkened runtime ground shading treatment and perimeter-only feathering, preserving original albedo, metallic/roughness and normal texture maps. Grass source's emissive map is retained but deliberately disabled on ground.
- Integrated the full-detail tavern as an accessible open-roof hall in the forest clearing, facing the player approach, with simple wall/hearth colliders and a 2.1m collision aperture. Existing doorway visual was probed at the 8â€“9ft height range; an 8ft capsule traversed ten test locations without obstruction. Character rigs and scales remain unchanged.
- Godot 4.5.1 graphical PC scene and screenshot confirmed, nine relevant smoke tests passed, all original embedded/extracted source image bytes verified. Physical Android rendering/frame-rate verification, more sophisticated biome transitions and tavern roof/furnishings remain future steps.

## v0.3.190 â€” fitted male leather armor with equip visuals (2026-11-27)
- Adapted the recovered female leather armor design to the original user-approved 84-bone male rig; changed only armor geometry/weights. Original male and female assets remain unchanged.
- Exported a fitted standalone male armor GLB and an armored male GLB that retains the exact original male binary buffer, skeleton hierarchy, Running animation and full-resolution embedded textures.
- Male Leather Armor on the Body equipment slot selects the armored model in the inventory portrait and active game world; unequipping reverts the male to his original appearance. Added armored male variant to Humanoid Animation Lab.
- Godot 4.5.1 headless import and targeted armor/inventory/PC smoke tests pass. Hardware visual and release-artifact verification remain separate gates; see `TEST_CHECKLIST.md` and `KNOWN_ISSUES.md`.
## 2026-11-27 â€” documentation continuity milestone
Nine root documentation files established/updated from repository and existing docs; no gameplay, tracked asset or build configuration changes; no application version increment. Verification and commit SHA recorded in `HANDOFF.md` after push.

## v0.3.188 â€” latest observed local version
`version.properties`: versionCode 209, versionName 0.3.188; checkout commit `ca48539` message: "Publish final PC fullscreen update as v0.3.188". GitHub binary artifacts not independently checked by this audit.

## v0.3.186â€“v0.3.187 â€” PC camera/loading and fullscreen follow-up
`docs/pc-free-mouse-look-startup-v0.3.186.md` documents mouse-driven camera and forest first-entry staging. Recent commits `d0d0bd8` and `e00dcdc` add Windows auto-update, F11 fullscreen and fix F11 from maximized windows.

## v0.3.185 â€” dual-platform build and PC inputs
See `docs/pc-windows-dual-platform-v0.3.185.md`.

## v0.3.184 â€” combat foundation
See `docs/combat-foundation-v0.3.184.md`.

## v0.3.174â€“v0.3.182 â€” tabs, bestiary, casting, quadruped
See `docs/inventory-tabs-and-spawn.md`, `docs/forest-bestiary-roaming.md`, `docs/lean-cast-v0.3.176.md`, `docs/quadruped-wolf-import-v0.3.182.md`.

## Earlier Android and sprite history
`README.md` records the long version history starting with v0.3.53 and prior builds. Preserve it as historical record; do not rewrite or replace that history with this index.


## v0.3.192 â€” 2026-11-27
- Replaced grass with 3,028-vertex user source + original PBR; moved original to asset review.
- Added terrain hole underlays, nearby-material edge-only feather shader and in-game 0â€“30in live saved blend slider.
- Saved fullscreen/window position/size and first-/third-person camera perspective and zoom/FOV.
- Inventory now truly pauses world/AI/clock; resumes on close.
- Added ornate 4-tab equipment/item/material/quest UI with actual player model, actual quest progress, 15 equipment slots and save migration for Secondary, new tests and documentation.

## v0.3.193 â€” 2026-11-27
- Imported 4 original high-resolution forest-clutter sheets as 48 separated named variants, preserving full-res PBR image bytes and moving originals to Beastiary Review.
- Added 40 active biome-aware instanced clutter types (1,666 decorative placements): grasses, ferns, plants, rocks, leaves, twigs, branches, mushrooms, moss-like growth, roots, pinecones; 8 extra broadleaf variants retained and 4 requested short-grass models remain missing.
- Matched irregular terrain mesh rim elevation and lightly normalized same-type tile edge albedos via world coordinates while retaining per-material blend slider and original tile interiors. Added source/checksum/regression gates and PC visual review.

## v0.3.194 â€” 2026-11-27 â€” Inventory visual foundation
- Refreshed functional 4-tab desktop inventory with 10 distinct high-quality custom 9-slice/portrait assets, dark leather panels, crafted bronze trims, responsive selection, clear 15-slot character equipment panel, compact 5e stats, corrected icon grid and selected item descriptions.
- Hide in-game HUD when paused inventory opens; restore on close. Retain player models, save migration and all item/quest gameplay. Added landscape geometry and portrait/HUD regression testing; all local tests passing. Android/Windows release verification separate.

## v0.3.195 â€” 2026-11-27
- New 512px generated carved bronze panel/slot/button/tab skins, embossed leather and high-resolution stone platform portrait backdrop; keep live game character model and skeleton.
- Connected 11x3 inventory grid, enlarged framed selected-item metadata, decorative upper status strip, clearer layout for four tabs. Correct stale equipment-slot descriptions: Chain Mail -> Body and Longsword -> Main Hand even if a previously selected slot differed. Added screenshot review and regression tests. No gameplay mechanics altered.

## v0.3.196 â€” 2026-11-27
- Replaced generated Equipment UI imitation with original user's approved bronze/leather artwork, exact pixel crops for menu, stats, inventory grid and details, eight right-sided slots adapted from existing source, retained 15 functional click targets and original 3D character preview. Dynamic inventory selection/equipped item icons, stats and gameplay state unaffected; other three tabs remain on their existing designs. Added source-sha integrity and desktop layout regression gates, real hardware-rendered screenshots and review records.

## v0.3.201 â€” playable goblin and modular equipment

Adds the female goblin and female human fitting models, equip/unequip leather, face zoom and hair sizing in the desktop creator, revised inventory and menu artwork, and improved ground blending.

## v0.3.202 local release candidate

The user-supplied Female No Race Base is the only playable character. Height, frame width and body depth are saved and available in the creator. Experimental weight and muscle sliders were removed. Existing character selections resolve to the sole playable model. The female base is unarmored and contains its original 66 joints and ten source animation clips. Creator, saved scale, PC controls, inventory and terrain headless checks passed. Physical device and equipment fit verification remain outstanding.

## v0.3.204 creator scale correction candidate
- Replaced contaminated cropped UI composites with clean source-derived nine-slice panels/buttons and slider textures. Original 1900x1900 and 1673x940 source images unchanged. Local Godot4.5.1 tests creator_workshop_smoke and creator_v204_scale_smoke pass. Release and physical screenshot QA pending. See docs/creator-scale-v0.3.204.md.

## v0.3.205 â€” Creator UI compact styling and pedestal
Actual desktop render validated smaller navigation and arrow borders, stronger active selection, bright slider rails, caption spacing and clean isolated stone stage beneath existing character feet. Original source art, original female 66-joint rig and game mechanics unchanged. Updated stale legacy creator preview regression to dedicated scene. Publication verification separate.

## v0.3.205 publication verification â€” 2026-11-28
GitHub Actions run 46163037849 completed SUCCESS, including production signing and stable release publication. Release v0.3.205 targets d5a5f4043a08780214c12c885a50cfda55f87ef2. Verified public Android APK (540573185 bytes), Windows x64 ZIP (544121874 bytes), and both live updater manifests at /releases/latest/download/{update.json,windows-update.json}: versionCode 226, versionName 0.3.205, matching release download URLs and SHA-256 digests. Android manifest SHA d5d78ce51abc587981918c7027f62631e94d3a1f3b6341ebd72ce34607d83acf; Windows manifest SHA bd64bd7de555672e09fa9a176f71138e7d184f6c528310ebaec7024ef83039ea. On-device visual/UI operation remains unverified.

## v0.3.206 â€” Head-fitted modular hair/beard and XYZ placement
- Scalp crown / chin aligned to actual head bone using asset-specific mesh upper bounds; three supplied hair variants and full beard follow the existing 66-joint female rig without modifying it. Hair/Beard panels consolidated and have X/Y/Z centimeter nudges plus Reset; Hair Size now visually matches the gold control family. Positions saved via appearance.cfg and reused by game/inventory. Creator preview lighting softened; original source maps unchanged.
- Ten local Godot 4.5.1 smoke tests passed, four real rendered variant screenshots captured. Physical/device/publication checks reported separately.

## v0.3.206 publication verification â€” 2026-11-28
GitHub Actions run 46165658216 (Godot Android and Windows) completed SUCCESS. The production signing identity passed the existing release signature verification, and stable release v0.3.206 targets source commit d9033a5ea3dd2429080ff08c500fc28fb2760bbd. Verified public APK Android-DnD-Roguelike.apk size 540581920 bytes SHA256 e95625c6ae8e63dca77dbdda9b7ef53382e2c05ea2d9bcf382b89249a2759969; Windows ZIP Forests-of-Hell-Windows-x64.zip size 544131935 bytes SHA256 44cdfbc5d8343656fc258512de41b1fc0872a275899af368dc41c26e9018f024. Verified public latest/download/update.json and latest/download/windows-update.json: versionCode 227, versionName 0.3.206, exact release download URLs and matching APK/ZIP SHA256 checksums. All 10 local Godot 4.5.1 creator/inventory tests passed. Visual check on physical Android device remains unverified; rigid unrigged hair strands have no independent deformation.

## v0.3.207 â€” independent hair fitting and stable style switching
- Fixed Wavy offsets/size wrongly carrying into Short/Braid while labels remained stale. Each style now saves and restores its own X/Y/Z and Hair Size; the previous configuration migrates only to the selected hairstyle. Existing head BoneAttachment remains stable through selection; only changed mesh is swapped, avoiding an initial ground-origin flash. Slider saves immediately. Source assets unchanged.
- Godot 4.5.1: 11/11 local creator/inventory/camera tests passed; real OpenGL screenshots checked. Android/Windows published release checks separate.

## v0.3.207 publication verification â€” 2026-11-28
GitHub Actions Godot Android and Windows workflow run 46169088954 completed SUCCESS, including production signing/identity verification and stable release publication. Release v0.3.207 targets source commit ae74b31d604c80c733c1b014f610fbbdb0e4cdb7. Verified public Android-DnD-Roguelike.apk size 540590301 bytes SHA256 cef2fe3d8a205b551a37dbe9a2d3aac2f3bc16f96135271e72f51784a48063c8 and Windows ZIP Forests-of-Hell-Windows-x64.zip size 544138520 bytes SHA256 a6a9d46144a1c788649a02d3362bdae00872f1bc868f063f7a02ebae48ca6512. Verified both live /releases/latest/download/update.json and /releases/latest/download/windows-update.json return versionCode 228, versionName 0.3.207, matching exact public release URLs and checksums. Local Godot4.5.1 11/11 regression smokes and 1673x940 GPU screenshots passed. Physical Android device/touch and walking hair behavior remain unverified; supplied hair is static and rigidly follows the real head bone. No original skeleton, bone maps, animations, texture quality or source GLBs changed.

## v0.3.208 â€” 2026-11-28
- Added 12 creator hair color presets, a custom hair color picker, immediate model tint and persistent color in world/inventory, while retaining exact hairstyle size/XYZ settings and original hair textures.

## v0.3.209 â€” 2026-11-28`n- Replaced overlapping Hair Color swatch grid with compact named presets and a custom color picker, preserving color persistence and per-style fit.`n
## v0.3.210 â€” Windows updater file-lock repair
- Wait for the game and all OS-level EXE/PCK file handles to release before replacing files. Preserve separate rollback backups, validate installed SHA256, and show accurate timeout/restart instructions. Old legacy backup files are not overwritten.

## v0.3.210 follow-up â€” changed-only installer
- Skip overwriting byte-identical Windows EXEs, allowing changed PCK updates when Windows System still holds the original EXE image handle. Verified local v0.3.209 recovery and both package checksums.


## Ears v0.3.211 â€” 2026-11-28
v0.3.211: Added 6 selectable textured ear pairs with profile icons, saved XYZ/scale/spread per style, skin-tone picker and calibrated body/ear tint. Rigidly follows original head bone; originals and full PBR textures untouched. Local regression tested, release pending.

## v0.3.212 â€” creator preview camera and ear rotation
Removed four obsolete arrow/zoom buttons under character preview. Right mouse drag vertically moves preview camera height (left mouse drag still rotates; wheel still zooms). Added per-style saved mirrored ear Pitch/Yaw/Roll with manual +/- buttons and Reset Rotation. Rotates each ear at its inner attachment-edge pivot so default orientation still matches v0.3.211. Fixed Ear XYZ nudge/reset to apply live. The user-supplied extra ear/head geometry was retained, not generated. Updated tests/docs; no updater changes (user resolved separately). Local smokes 16/16 exit0, five preexisting dummy-renderer cleanup errors; live Android and release artifacts need independent QA.

## v0.3.212 verified publication â€” 2026-11-28
Godot Android and Windows workflow 46189993001 completed SUCCESS on source commit e54f612ad5036358f0c73e992c8d53ec6601d627. Production export, Windows package, APK production signing identity, artifact upload and stable release all succeeded. Release v0.3.212 targets that exact commit; APK Android-DnD-Roguelike.apk 557830282 bytes SHA256 c03d19d81153989b14e3a616f0978e7f079f39aa442aa9313355ef2fb31d8c6e; Windows ZIP Forests-of-Hell-Windows-x64.zip 561311813 bytes SHA256 12904b28b6810062813371d7030bed7ccf1f3fe15f434aea46557378489091fc. Verified both live releases/latest/download/update.json and windows-update.json HTTP200, versionCode=233, versionName=0.3.212, versioned v0.3.212 asset URLs and matching APK/Windows SHA256. 16/16 local Godot regressions exit0, 5 previous dummy-renderer cleanup errors with success markers. User-reported Windows updater resolution is outside this release; updater sources unchanged. Physical Android and manual drag/ear seam approval remain unverified.

## v0.3.213 â€” source-PSD character creator and medieval textured lettering
Used the user's layered Body PSD as the real interface artwork, moving right panel outward and enlarging/reframing live character preview. Original title/left/right art, buttons, 3 Body slider tracks/markers, value boxes and gender icons are individually reusable. Replaced plain lettering with dynamic Cinzel Decorative/MedievalSharp antique gold outlined/shadowed engraved grain, via reusable creator_fantasy_theme module. Existing hair/ear positioning, skin tint, character saves and navigation preserved. No global game UI replacement yet and no unsupported new rig. Tests updated for intended panel changes and PC eye-height test now accounts for saved height scale. 17 local tests pass; signed publication and mobile checks separate.

## v0.3.213 verified production publication â€” 2026-11-28
GitHub Actions Godot Android and Windows run 46200519761 completed SUCCESS against source commit 3c93a1065b265f8c2d324283c72eb3d0e7247972: both Godot exports, Windows packaging, existing production APK signing identity verification, artifact upload, and stable release publication passed. Public release v0.3.213 targets that exact source SHA. APK Android-DnD-Roguelike.apk 559712746 bytes SHA256 6bce547f774d430bea078c54201aef104ad2df1d4b6edef993f69da9c9089d41; Windows ZIP Forests-of-Hell-Windows-x64.zip 563152860 bytes SHA256 6fbf406dcaf9aaa5819ca93d28180d94ae5922fb9ecaed045e576d2bde12b772. Both live /releases/latest/download/update.json and /windows-update.json fetched HTTP 200 with versionCode 234, versionName 0.3.213, matching exact release URLs and asset SHA256. Local 17/17 Godot4.5.1 regression suite success with five preexisting dummy-renderer cleanup errors. Physical Android device interaction, landscape/portrait typography and user approval remain outstanding. Unrelated local edits/updater code deliberately untouched.

## v0.3.214 â€” creator fitting and tavern campfire
Aligned user PSD male/female icon artwork with actual clickable button frames, moved Appearance left panel down 38px. Made Hair/Beard/Ears preview selection horizontal scroll rows with user-model thumbnail images, vertically scrollable panels, PSD gold rail/diamond HSliders instead of +/- on XYZ/scale and ear Pitch/Yaw/Roll/spacing. Added Beard Scale and independent beard profile persistence. Fixed switched Human/Aquatic meshes/icons and migrate existing per-style fitting profiles to their proper models. Skin Tone now has six disabled race placeholders, two functional independently saved custom color swatches and picker; Makeup untouched. Imported original 29-component animated campfire from user FBX with all original HD 2048px PBR maps, looping playback, subtle warm light and collision by tavern, no gameplay fire mechanics. All 17 prior tests and four new focused tests pass locally; known headless renderer cleanup errors persist. Release pending.

## v0.3.214 verified production release â€” 2026-11-28 US Eastern
Godot Android and Windows workflow run 46205818922 completed SUCCESS against source 6abcf103794ce658f9bff8c9b7622e59662aa718. Verified both Godot exports, Windows x64 package, existing production Android signing identity, artifact upload and stable release publish; public release v0.3.214 targets exact source commit. APK Android-DnD-Roguelike.apk 610418232 bytes SHA256 cc1823f5937543ae8b575b22b03506ff9114c3b48f61aa7679ecad246d3c510e. Windows ZIP Forests-of-Hell-Windows-x64.zip 613781987 bytes SHA256 19878a689fc0304f0b862c15f8de14466c081f3cbff68bc25943239db14996d3. Verified both public /releases/latest/download/update.json and windows-update.json HTTP200, versionCode=235, versionName=0.3.214, versioned v0.3.214 URLs, and correct respective asset SHA256. User's appearance.cfg restored precisely to private original backup SHA256 C167EA8E8112F4569DBDE961684738DBF19673A230F54924349A4E6562FC8025 after tests; original hair fits preserved, ear mapping will migrate when new game is loaded. 17 original Godot regressions and four new focused smokes passed locally; preexisting headless dummy-renderer warnings remain. Physical Android/installed Windows UI, user ear/beard fitting and in-world campfire visual acceptance not yet done.

## v0.3.215 combined gameplay update. Introduced 17-race left PSD menu, 19 subrace options in scrollable right panel, 11 incomplete ! labels with inherited parent appearance, 23 exact sheet profiles; randomized per-choice height/skin; applied sheet ear/frame/weight, activated 6 race skin swatches plus existing 2 custom slots; saved and restored manual race customization. Expanded height 2ft6-10ft, weight40-300lb, frame.25-2 and real scale caps, auto camera framing. Fixed premature enemy attack animation reset by playing complete original Goblin2.5s and Twig2.367s clips at rate fitting existing1.5s cooldown; Beetle lunge unchanged. Fixed three campfire flame cards with erroneous static scale while retaining original wood source, 29 animation nodes and HD textures. Locally verified 17 existing and new focused tests, creator/campfire GPU screenshots; publication verification separate.

## v0.3.215 verified production release â€” 2026-11-28 US Eastern
Godot Android and Windows GitHub workflow run 46211772317 completed SUCCESS against exact source commit 7645f9872debbbf79721120780f7f26d3d5caf3a. Both Godot exports, Windows packaging, production Android signing/identity, artifact upload and stable publication passed. Public tag v0.3.215 targets the exact source commit. Release assets: Android-DnD-Roguelike.apk 610448105 bytes sha256 a022d9812c3770231f6467e25653ba6c49b6e5b4233b9593df0ecdd85e0319a0; Forests-of-Hell-Windows-x64.zip 613809770 bytes sha256 02efcb5e2f65b0175ec0116966510f732924280aa1ea818b6b65a3fd173f3bdb. Both LIVE releases/latest/download/update.json and windows-update.json returned HTTP200, versionCode236, versionName0.3.215, v0.3.215 versioned download URLs and respective correct matching artifact SHA256. User original appearance.cfg was verified restored EXACTLY from private backup with SHA256 A828EE319E95305C06617BF2D485A1CE01BEA25A4D23B9DA08C25DFA265EAD02 after tests. Original 17/17 regression suite passed and 7/7 focused race/body/combat/campfire/legacy UI/mapping tests passed; known headless dummy-renderer cleanup warnings remain. Physical Android and installed Windows gameplay/user visual acceptance not verified. Preexisting unrelated local modifications intentionally unstaged.

## v0.3.216 â€” moving attack animation blending

- Player now keeps walking/running/sneaking leg animation active while executing the original upper-body melee strike; original movement controls, cooldown and damage rolls unaffected.
- Goblin Warrior now retains walking/running legs while its complete original Axe_Spin_Attack plays on upper bones, still fitting the previous 1.5-second attack cadence.
- Stationary attacks use the original full-body clip; a filtered runtime Blend2 with TimeSeek/TimeScale and short fade avoids animation interruptions and resets for successive attacks.
- All supplied 66/28/72-bone skeletons, full bone maps, source animation tracks, native meshes, full-quality texture/materials preserved; Twig Blight and Fire Beetle gameplay unchanged.
- Local legacy regression 17/17 and seven additional cross-feature checks pass; independent pose differences and actual player movement tested; GPU screenshot captured. Physical-device acceptance pending.


## v0.3.216 non-loop locomotion edge case
v0.3.216 final gait fix: original Goblin Warrior Movement_WalkMale_01_Standard and Running clips import with Animation.LOOP_NONE, despite original player walk looping. Filtered Attack Blend2 now uses an independent locomotion AnimationNodeTimeSeek and per-physics source-duration clock to repeat these unmodified original non-loop clips without changing their imported loop metadata, keyframes, skeleton, mappings, textures or original motion. Test godot/tests/layered_loop_v216_smoke.gd passed: after >2 loops thigh rotation continues changing by 0.108rad and matches same gait phase on cycle repeat (0.0rad), original animation loop_mode remains NONE and all original tracks/bones intact. This fix MUST be included in signed v0.3.216 commit/build; first commit 193fe18 is superseded and not accepted as final.

## v0.3.216 VERIFIED PRODUCTION RELEASE â€” 2026-11-28 US Eastern
The final corrected source commit f97d9cd38a36a5985bb7d5d9716d2a5cd0ab1aff published as v0.3.216 on both Android and Windows using Godot Android and Windows workflow run 46216565503, concluded SUCCESS including complete Godot import/export, Windows ZIP packaging, production Android signing identity verification, artifact upload and stable release publication. Earlier incomplete run 46216099805 from commit 193fe18 was cancelled before artifact upload/publishing and is NOT the released source. Verified release https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.216 targets f97d9cd. APK Android-DnD-Roguelike.apk 610469472 bytes sha256 15b07cfd1a82635a305ce8a2c5b6be29e1206dabb902e1c98ca1e0f4830c7d71. Windows ZIP Forests-of-Hell-Windows-x64.zip 613828983 bytes sha256 0102e5ca9ec964311ef73bf24649b6a70c4ad2335e6edc72394e048e1d9337de. Both actual /releases/latest/download/update.json and windows-update.json returned HTTP200, versionCode237, versionName0.3.216, versioned v0.3.216 downloadable URLs and exact matching respective artifact SHA256. 17/17 existing regression tests and 7/7 previous focused tests passed; four repeated final layer source/loop/world/combat tests also all passed on corrected source. User live appearance.cfg has newer customizations than old backup and was intentionally preserved; separate original/current private copy at G:/ChatGPT Projects/Forests of Hell/Appearance Backups/appearance-current-preserved-before-v0.3.216.cfg SHA256 DB87557B293390C379BC2F8605D1CF215B9B215CA283B25ECF3E58F0D886B9D8 confirmed exact at backup. No changes to skeletons/bone maps/animations/textures. Real installed Android and Windows user playtest remains unverified.


## v0.3.217 - candidate local

## v0.3.217 (2026-11-28 US Eastern) - Imported weapon library, music, hostile raiders
Status: locally implemented and tested; production publishing and physical-device review NOT YET VERIFIED.
User-provided G:/ChatGPT Projects/Forests of Hell/Weapon Import contains 72 named weapons in 37 sheet-aligned categories; source hash review found 70 unique GLBs, two pairs byte-identical. Exact original 70 distinct GLB bytes (1,162,193,988 bytes total), 19-clip animation package GLB (15,943,616 bytes) and supplied Menu Song.mp3/adventure song 1.mp3 copied without compression/downscale/source alteration. Every provided complete 66-bone animation joint map was checked against original female_no_race_base.glb: same full bone count, names, hierarchy and original joint rest transforms; no substitute or new skeleton, maps, poses or clips. Original model PBR material channels remain embedded in GLBs; Godot local extraction produced 179 source maps and 3 from animation pack, 179/179 weapon map import settings compress/mode=0 (lossless) and process/size_limit=0 (no downscale). Whip source explicitly contains scalar PBR material and no texture map; do not invent one.
weapon_manifest.json preserves all 72 named variants and full item-to-source SHA, source family and variant mapping. weapon_catalog.gd lazily attaches existing source mesh to original mixamorig_RightHand BoneAttachment3D without altering GLB bytes; family-based original authored clips are imported in complete 19-clip Weapon namespace following 66-bone gate. Currently inventory Main Hand selection changes the visible equipped weapon and strike clip; new selection UI for individual variants and true ranged-projectile mechanics are not implemented. The 2014 5e rule defaults and existing in-game attack timings/damage movement preserved. The existing catalog requires no new race skeleton.
world enemy auto-spawn replaces Goblin Warrior with Hostile Adventurer on exact original 66-bone user player model; random actual race+subrace profile, skin color, size, ears, hair and beard, source scimitar variant, original walking+upper-body sword slash, 2014 5e Bandit stats (AC12,HP11,scimitar +3,1d6+1), pre-existing 1.5-second test combat cadence. Fire Beetle and Twig Blight preserved. In-world Goblin Warrior spawn disabled (historical bestiary and test code retained to avoid regression). Quest display updated to Forest Raiders, historical save progression key intentionally preserved for compatibility.
ForestLoading persistent music AudioStreamPlayer switches original songs menu -> world -> menu, loops each, volume -26 dB (low). No permanent user volume preference added.
Source 66-bone animation rig test, actual live equipment swap and authored attack, eight generated raiders across five races, original music transitions, no-Goblin spawn and 12 focused legacy+new smokes PASSED. scripts/test_creator_psd_v213.py 17/17 existing regressions PASSED. scripts/verify_weapons_v217.py passed exact SHA/material/clip/source count gate. Local Godot 4.5.1 import complete EXIT0. Existing Godot dummy-renderer/ObjectDB exit warnings remain. The private appearance.cfg restored after regressions, verified same SHA256 D7B460BC15D2DA349474C3CB916E0852C89D8001555853F17F499868BBF9AE51 as original pre-test backup G:/ChatGPT Projects/Forests of Hell/Appearance Backups/appearance-before-v0.3.217-testing.cfg.
USER ASK: Future repeatable fur texture on colored skin is feasible with tiled detail albedo/normal and a masked skin-only shader. No user-supplied fur patch exists in Weapon Import or Songs; DO NOT generate substitute texture, do not claim this feature implemented. Await actual high-resolution fur patch from user, then implement full-resolution repeat on supplied skin UVs/material layers.
Known unverified items: Real Android installed playtest, Windows visual quality, weapon orientation/alignment for each category, texture channels on production export, animation-to-hit timing with projectile weapons (not built), huge 1.16GB source library APK size/budget, automatic release/download manifest validation. Preserve preexisting unrelated modified godot/project.godot and front_menu.tscn and other untracked files. DO NOT stage them.


## v0.3.218 ? supplied fur and compact content delivery (2026-11-28)
v0.3.218 CANDIDATE (not yet verified published): Added 2048px supplied bugbear fur detail to Skin Tone, with enable checkbox, independently saved fur color and repeat density; preserved existing body skin and PBR maps. Added first-install resumable GitHub PCK downloader, six asset groups per platform, checksum-addressed cache, export pipeline for compact installers with original character/music/game functionality. Smoke tests passing locally; signing/public release and device QA pending.


v0.3.218 local gate follow-up: 17/17 existing regressions, 6/6 weapon/music/raider/layered combat checks and 3/3 new fur+installer checks passed. GTX1080Ti GPU fur comparison after clean-source-island mirrored tiling shows black UV gaps corrected and underwear visible; source image/UV atlas unchanged. Public signed compact installer, downloaded PCKs and device QA remain unverified until GitHub workflow succeeds.


## v0.3.219 ? Fur normal and inventory visuals (2026-11-29)
v0.3.219 CANDIDATE: new independent fur normal-map depth slider using unmodified supplied 2048px RGB map; restyled inventory using existing ornate PSD gold/dark assets with model-backed source weapon thumbnails and broken-image indicator for owned items lacking matching 3D assets. Empty slots no longer display placeholder item art. Source commit/release verification pending.


## v0.3.219 local QA evidence
v0.3.219 verification follow-up: local Godot 4.5.1/GPU gates PASSED: 17/17 legacy creator-PC suite, 8/8 targeted mobile and desktop inventory / fur tests, and 6/6 weapon/music/raider/layered attack tests. NVIDIA GTX1080Ti OpenGL3 screenshots reviewed at G:/ChatGPT Projects/Forests of Hell/Creator Review/inventory_v219_gpu.png and fur_v218_comparison.png (v219 normal map active). Model-sourced Longsword thumbnail and broken-image Ration indicator confirmed on GPU, original character PBR preserved. Original user appearance settings restored exact SHA C557326BA96040CC1F62525409996DF48EA1ECD6916568F084600B5671173ADF. Preexisting Godot renderer cleanup warnings persist; real device testing is pending. GitHub production release remains unverified until CI succeeds.


## v0.3.219 verification / production gate
v0.3.219 VERIFIED PRODUCTION RELEASE 2026-11-29: final commit 7ac125bc955d3f48aefaf52aa63330fbb805b6ec published at https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.219 by Godot Android and Windows workflow run 46229001369, final conclusion success, including checkout, full Godot import/regression suite, 6 Android plus 6 Windows PCK export, compact installer exports, Windows packaging, production Android signing certificate verification, artifact upload and stable release. Release targets exact source SHA and has 19 files. Signed Android APK Android-DnD-Roguelike.apk 51,194,189 bytes SHA256 e3659d60ee6f4e5015dd8d5850a65b94a2db2afc29cc78c14a874fc6e483076b; Windows ZIP Forests-of-Hell-Windows-x64.zip 58,869,218 bytes SHA256 c68ca687563a3a990b182ce7a053bcfde79a4c25b75e863eedbca8688d78721f. Both public update.json and windows-update.json fetched and validated versionName0.3.219, identical release digest; both content platform manifests fetched, all 6 packs each matched actual published size and GitHub SHA256. In-game automatic updater and first-launch pack download on an actual Android phone/Windows installation remain unverified. 17/17 prior creator/PC regressions, 8/8 fur/inventory focused, 6/6 weapon/music/raider/layered combat tests passed before commit; local NVIDIA GTX1080Ti GPU inventory/normal rendering passed. User appearance.cfg unchanged, exact SHA C557326BA96040CC1F62525409996DF48EA1ECD6916568F084600B5671173ADF. Known limitations: 3D thumbnail preview budget 10 simultaneous models and actual phone GPU performance/visual quality needs playtest.


## v0.3.220 â€” Fur shells, fitting room and inventory styling (2026-11-29)
v0.3.220 CANDIDATE: true 3D undercoat+guard shell fur with independent Skin Tone length/density, original full-quality masks; dedicated developer Equipment Fitting Room XYZ/PitchYawRoll/Scale per variant/hand, animation preview/frame control and per clip speed/save/export wired to player and hostile NPC; no bright orange inventory selection glow. Source and GPU smoke tested; public signing/release pending.


## v0.3.220 animation-rate preview regression gate
v0.3.220 prepublication fix: corrected fitting-room preview animation speed to use the AnimationPlayer speed_scale exactly once (play custom_speed=1). A new smoke assertion verifies selecting 1.50x produces get_playing_speed()=1.50, not 2.25. Existing actual player/NPC rate multiplier and combat cooldown were already correct. Change is bundled in the same source version 0.3.220/code241 and original prepublication build is automatically cancelled by concurrency.cancel-in-progress.


## v0.3.220 â€” Verified final release and outstanding device QA
v0.3.220 PRODUCTION VERIFIED 2026-11-29. GitHub Actions Godot Android and Windows run 46274293312 completed success from exact source commit aa04f586623f187fca1b7391dbf12cf79a143e3e; release https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.220 published 2026-11-29T14:58:03Z. All import/rig/fur/fitting/inventory regressions, downloadable content pack export/mount, compact Android/Windows export, Android production signing identity, artifact upload, and release publication passed. Public assets 19 including 12 PCKs and update.json, windows-update.json, content-android.json, content-windows.json. Each platform's six content PCK sizes and SHA256 digests matched its downloaded public content manifest. Both update manifests matched installed release APK/ZIP digests and versionName=0.3.220. Signed Android APK size 51,241,390 B SHA256 1b25bcf442bfaa8911ca7b6db7246082bae273a436610d37f3379d207973de7a; Windows ZIP size 58,909,305 B SHA256 a2a27e9420f8d88b755035037582e6ab3a822774507d85a983269fd360c29dde. Godot v0.3.220/code241. Source 1254x1254 original masks remain byte-for-byte and the original 66-bone Skin/Skeleton and all bone maps untouched. In-game first launch download, actual Android device FPS, fur body-region mask, touch controls, and secondary-hand IK are NOT device verified. User must manually fit each weapon; bundled defaults remain {}, with local profile export for future approved release. Legacy v0.3.219 preserved as rollback.
v0.3.220 RELEASED VERIFIED: 5+3 skinned 3D shell fur, adjustable undercoat and guard mask length/density, full original source assets; 37-category equipment fitting room with local per-variant/hand/clip transforms and speeds including preview-speed correction; muted bronze inventory selection; signed compact Android and Windows releases plus 12 verified downloadable PCKs.


## v0.3.221 â€” immutable cached assets, shell fur, square inventory, stable weapon fit (2026-11-29)
v0.3.221 source candidate: immutable v0.3.220 pack URL/SHA reuse all six Android+six Windows PCKs; stable source/import/Godot fingerprint and selective future change builds; no player cache wipe or texture/compression change. Undercoat 5 compact shells default .005/max .015 model units, outer alpha-tip fade, guard and original full-quality masks untouched. 15 ornate dark-bronze square 76x76 equipment slots, square item grid, original value_box.png reused. Weapon-fit XYZ/Pitch/Yaw/Roll/Scale moved from engine-managed BoneAttachment3D to child WeaponFitOffset with quaternion visual-anchor compensation, pauses animation during fitting; source 66 bones and all GLBs/animations untouched. 12/12 local Godot regressions, GPU extreme fur/UI/55-degree axe screenshots and full original asset SHA/rig checks passed. Source release v0.3.221/code242, signed/public publication still pending; real Android cache/FPS and two-handed IK unresolved. Details docs/content-cache-fur-inventory-fitting-v0.3.221.md. Original appearance.cfg and hero.cfg restored byte-identically; old unrelated worktree edits/untracked files untouched.


## v0.3.221 portrait inventory geometry
Also made every original mobile/portrait equipment button a genuine square (side = max(64, min(82, row spacing âˆ’ 1))), without changing approved model, tabs or touch actions; a separate no-PC-override regression test and CI gate validate all 15 and minimum 44px.

## v0.3.222 â€” original-skeleton finger grip fitting (2026-11-29)
Original 66-bone user rig unchanged (SHA256 739554a67c1a3d7be2b591f965751b8a41ab8f29aa1fccdc5d13eef8b19655f8); 40 existing finger joints, 30 skin-weighted, independently poseable after imported animation using one SkeletonModifier3D (no bones created). Fitting Room adds enabled grip, five finger curl sliders, spread, thumb opposition, Open/Standard/Tight presets and Save hand grip. Stored per weapon variant/hand with optional animation overrides in existing user://weapon_fits.cfg; export JSON preserves settings; world player and hostile humanoids use same fitted profile. Existing weapon XYZ/rotation/scale and original PBR/animation/texture files unchanged. Local Godot 4.5.1 import passed; new rig/hand/save/export/clip smoke PASS, existing fitting-room/axe Roll regression PASS; NVIDIA OpenGL GPU screenshots show fingers moving from open to tight and tight pose stable for additional 120 frames (zero pixel drift). Source versionName 0.3.222 / code 243; signed public release and installed-device validation PENDING. User weapon_fits.cfg restored exactly SHA256 750528eec84e89ce0355ff5e69cf46d372648b9ac6da66478a92603cadadcc61. See docs/hand-grip-fitting-v0.3.222.md. v0.3.222 (source candidate): manual per-finger weapon-grip profiles with optional clip overrides, thumb opposition, spread, presets, persistent export and runtime modifier. Legacy fit regression passed; public release pending.

## v0.3.222 â€” verified production release (2026-11-29)
Production verification 2026-11-29: GitHub Actions Android/Windows run 46293112755 completed SUCCESS against final source commit b885756a31771007d65e50fb0c1040111ab48a99, public release https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.222 with signed production APK (51267066 bytes, sha256:f6a38799793422b80f6f7a0d68801b5fbbc27dcb2cc9b81d03f6408fd4fabc92) and Windows x64 ZIP (58931218 bytes, sha256:b98a1ee1ab4a38e502091b33c21c164487f5e891ded3111b1ac47054d2af749b). Both public release and latest updater manifests were checked HTTP200, versionName=0.3.222, versionCode=243, matching source downloads and SHA256 digests. Both content manifests reused all 6 original published Android and all 6 Windows packs, sizes and checksums matched previous public assets; no re-download of intact cached PCKs expected. Existing source texture/GLB/skeleton/animation byte identities preserved; local 66-bone/40-finger regression, unequip reset, same-hand preview, off-hand GPU probe and 120-frame pose stability passed. Installed Android/Windows updater and actual device performance/hand visibility still need user verification. Original user's weapon_fits.cfg restored SHA256 750528eec84e89ce0355ff5e69cf46d372648b9ac6da66478a92603cadadcc61.

## Infrastructure-only: skip unchanged GitHub pack exports (2026-11-29)
Game remains v0.3.222/code243; no gameplay, original GLB, texture, rig, bone map, animation, save, or signing changes. Production CI uses prior verified GitHub release source fingerprints plus SHA/size metadata to skip export of unchanged Android/Windows content PCKs entirely, rather than rebuilding and pruning them. Original cached pack URLs/digests are unchanged. New changed-pack SHA/size and manifest coverage gates, incremental Windows pack mount smoke, and unchanged all-new-pack mount smoke are retained. A separate sparse blobless-checkout GitHub workflow tests infrastructure changes without releasing an APK. Local tests passed for zero, two, and twelve new packs, corrupted files were rejected, and actual Godot4.5.1 mini-PCK mount passed with one changed and five reused references. Production workflow GitHub-run verification and first actual optimized gameplay release are still pending. Full game-build checkout, Blender step and full resource import are not optimized; mixed-pack releases do not perform the original simultaneous six-pack mount (changed pack mounts, original asset tests, and historical SHA validations remain). See docs/incremental-github-build-workflow.md. Infrastructure-only after v0.3.222: incremental content exports, selective pack integrity/mount gate and independent sparse checkout CI, without a new game version or binary.

## Independent infrastructure CI verified (2026-11-29)
GitHub Actions run 46296161393, https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/actions/runs/46296161393, completed SUCCESS on infrastructure source commit 4bf5314df41229c32f8cc051e3f8b8a4b51d20b5. The lightweight job passed partial/sparse asset-free checkout, mocked 0/2/12 content pack selective export cases, manifest and checksum corruption gates, and independent workflow trigger assertions. The normal Android/Windows release build was NOT triggered; the GitHub latest public game release remains v0.3.222 (release source b885756a31771007d65e50fb0c1040111ab48a99), and local version.properties remains v0.3.222/code243. Production measurement of the shorter asset-export stage awaits the next gameplay release; mixed-pack full historical combined mount is intentionally replaced by per-changed-pack smoke plus historical SHA/size checks. No gameplay, original assets, skeleton, texture, shader, bone map, save, signing or updater changes were made.

## v0.3.223 â€” wrist fitting, Animation Studio pan and procedural skin patterns (2026-11-29)
VersionName 0.3.223/versionCode 244 implements original-skeleton post-animation wrist Pitch/Yaw/Roll (disabled by default) alongside existing finger grips; per weapon/variant/hand/optional supplied clip persistence, export, and mirror. Humanoid+Quadruped Animation Labs and Equipment Fitting Room support right/middle/Shift+left camera pan and optional left-drag Pan mode; old rotate/zoom controls preserved. Appearance > Skin Tone adds None/Bovine/Striped/Spotted/Mottled/Depigmented/Freckled procedural 3D skin patterns and independently saved secondary color, size, coverage, softness, intensity and seed. Original 66-bone/40-finger source GLB and full original 19-clip weapon animation GLB SHA256 remain exactly unchanged, as do original source textures/PBR maps/fur masks. New optional shader uses original full-res albedo/normal in a transparent next pass without new meshes or skeletons; original fur passes still stack. 12 targeted local Godot headless regression suites passed including v223 combined marker. NVIDIA OpenGL3 screenshots show wrist pose change, no 90-frame drift, Bovine and Striped skin rendering, and native creator scroll controls. Player appearance/weapon fit saves privately backed up for exact restoration after tests. See docs/wrist-pan-skin-patterns-v0.3.223.md. Signed production GitHub release, updated Android/Windows downloadable manifests and device FPS/update verification must be checked separately, not inferred from local tests. v0.3.223/code244 candidate: saved wrist rotation per weapon/hand/clip, Animation Studio + Fitting Room camera pan, 7 configurable procedural skin patterns with saved second color and original source PBR, extended CI smoke gate. Production release verification PENDING.

## v0.3.223 â€” verified production publication (2026-11-29)
PRODUCTION PUBLICATION VERIFIED: Godot Android and Windows GitHub Actions run 46299117043 completed SUCCESS, source commit 06f88bacdf4426b795831d8140785edf175fb95e; https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/actions/runs/46299117043. Public release https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.223 targets exact source SHA. Signed Android APK Android-DnD-Roguelike.apk 51,288,149 bytes SHA256 f819f26316a40ff1df0410d0bef094db94673b815e3826213583062ca886c9b7; Windows x64 ZIP Forests-of-Hell-Windows-x64.zip 58,969,895 bytes SHA256 8a3bcbaf78a432c28a05e6864660ebda0afa2e20a6ea001091cf22b239fdde94. Both release-specific and /releases/latest/download/ update.json and windows-update.json fetched HTTP200, versionName 0.3.223 and code 244, URLs pointing to this release, exact public artifact SHA256 and byte lengths verified. Both release-specific and latest content-android.json and content-windows.json fetched HTTP200; each contains six PCK refs carrying original verified v0.3.220 release URLs and SHA/size, no newly uploaded PCK; unchanged source packs sum 1,990,777,648 bytes per platform. Production full import/regression, selective content reuse/compact installer export, Windows packaging, Android production signature verification, upload and release steps all passed. This is the first successful full game release through the updated selective PCK workflow. Original source 66-bone rig and animations/maps/textures unchanged; local wrist/pan/pattern GPU and 12 targeted regressions previously passed, and player appearance.cfg, weapon_fits.cfg, hero.cfg restored byte-identical after tests. Physical Android shell/pattern FPS, player update prompt and installed Windows updater/visual behavior remain unverified and require device testing. No forearm-twist or offhand IK implemented; separate ear meshes and fur strands are not pattern-colored.

## v0.3.224 â€” fitting-room sliders and saved preview presets (2026-11-29)
Candidate v0.3.224/code245: Equipment Fitting Room selectors, button text and overall spacing enlarged. All existing weapon XYZ/Pitch/Yaw/Roll/Scale and original-hand wrist Pitch/Yaw/Roll adjustments are now wide native HSlider bars with independent editable numerical LineEdit fields; SpinBox arrows removed. New separate preview-only named preset manager saves/loads/updates/deletes configurations, including selected weapon/variant/hand/clip, clip-override flag, exact position/rotation/scale, finger/wrist grip, playback time/speed/paused state, preview race/body sliders, camera position/rotation/zoom, model rotation and pan mode. Selecting a saved preset applies it immediately; Restore Working returns to unsaved values from before comparison. Preview preset data is isolated in user://equipment_fitting_presets.cfg, never automatically exported to user://weapon_fits.cfg, original GLBs or authored clips. The 66-bone original user-supplied skeleton and full animation map remain the same; no texture resolution change, compression or rig substitution. New strict production CI test fitting_presets_ui_v224_smoke and backward-compatible v223 wrist test using Range. Godot headless and real GTX1080Ti 1600x900 screenshot evidence: G:/ChatGPT Projects/Forests of Hell/Workflow Pipeline QA/v224_large_sliders.png and v224_saved_presets.png. See docs/fitting-room-presets-and-sliders-v0.3.224.md. Added large spaced slider-based Equipment Fitting Room controls (replaces tiny SpinBox arrows), precise editable numeric values, and named local preview presets with save/load/update/delete/restore. Expanded CI gate and validation.

## v0.3.224 â€” verified production publication (2026-11-29)
PRODUCTION RELEASE VERIFIED: GitHub Actions Godot Android and Windows run 46304261617 finished SUCCESS https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/actions/runs/46304261617, from exact gameplay source commit b9abb6904907da815a52cab9d1464414d0b1d72f. Public tag https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.224 targets same commit. Signed APK Android-DnD-Roguelike.apk 51,309,174 bytes SHA256 f94902b42dfae8a828d8653d79a8cc3dc89fca6c7565416b5a4207857599fa5f; Windows x64 ZIP Forests-of-Hell-Windows-x64.zip 58,968,833 bytes SHA256 6b99fd89064b8e89a0cc1a239079260d539accb81ca2b704fbaf82678a23d618. Both specific release and /releases/latest/download/ update.json and windows-update.json separately downloaded HTTP 200 and verified versionName 0.3.224/versionCode 245, exact published asset SHA256 values, expected artifact URLs and JSON manifest hashes. Both specific/latest content-android.json and content-windows.json downloaded HTTP 200, version code 245 and six validated PCK references each, all six same-source v0.3.220 content pack URLs/lengths/checksums reused unchanged per platform (1,990,777,648 bytes original content references per platform), no new large PCK uploads. Godot import/export, strict old fitting/wrist/skin/fur regression gate, new strict fitting_presets_ui_v224_smoke gate, incremental content reuse, production signing, Windows packaging, artifact upload, release publish all PASS. Local GPU preview validated real fitting sliders/preset controls, original 66 bone/40 finger skeleton and all original animation GLBs unchanged; local appearance.cfg, weapon_fits.cfg and hero.cfg restored byte-identical and new preset-test-only file removed. Physical Android FPS/visual usability and actual installed update prompt/Windows updater path remain UNVERIFIED pending end-user device testing. The separate local user:// preview presets are intentionally not exported or cloud-synchronized.

## v0.3.225 â€” male source rig, on-canvas grips, fixed patterns and ear fur (2026-11-29)
GAMEPLAY PATCH v0.3.225/code246 IMPLEMENTED, local strict smoke/GPU tested; publication not yet verified. Supplied Male Base No Race.glb SHA256 f2177fca8f04bf70b76dd1ac32c0e69a44052de454e9cf34eb67d8ef89c12bc0 (82 original bones/66 shared/40 finger/16 extras, 22,657 skinned vertices, all weighted extras preserved), 4 original 4096Â² PBR source textures unchanged. Male character actual Gender selector now swaps original imported model; world primary avatar follows saved gender. Male/female hair, beard and ear fitting arrays saved independently, initialized from female once. Original 19 weapon clips retarget through verified source/target rest maps with all 1,273 authored tracks and keyframes; strict direct female weapon animation path retained. Direct canvas HAND and HILT drag markers on original animated hand / normalized original weapon with Attach Grip aligns in hand space (2mm local target test); anchors saved per original asset variant and gender/hand; no source mesh/rig edits. Named fitting presets now only XYZ+Pitch/Yaw/Roll+scale; older snapshot data remains readable as position-only. Procedural skin pattern now uses original stable UV surface coordinates so pigmentation follows animation; both original ear meshes receive fixed UV patterns and original fur undercoat/guard shells, auto-calculated frontal inward ear density multiplier 0.2. Local 13/13 regression suites pass plus creator gender button; new exact strict production markers MALE_FULLMAP_V225_OK, V225_GRIP_EAR_UV_OK, CREATOR_GENDER_V225_OK. Actual GTX1080Ti screenshots confirmed original female/male markers, new bovine pattern and fur-enabled male, but hard UV-island seams and speckled shell fur remain visual limitations. Source skeleton/female original animation package SHA unchanged. Docs: docs/male-grip-skin-ears-v0.3.225.md. Android real device FPS, per-ear style inner normals, real installed updater behavior and pattern stability during locomotion remain unverified. Added selectable male character in creation and world, gender-specific accessory fits, all-tracks male rest-pose weapon animation retarget, 3D hand/hilt grip markers with auto Attach Grip, reusable position-only named presets, original UV-locked skin patterns on body + ear meshes, and inner-ear 80% fur reduction using the original shell masks.

## v0.3.226 - First interchangeable female goblin head (2026-11-29)

Female Goblin Face.glb user source imported byte-identical with all original 2048px PBR maps, UVs and no new skeleton. Appearance > Heads adds Original/Female Goblin (Test), live position/rotation/size fit with per-head, per-gender save and Reset Head Fit. New rigid BoneAttachment3D head on original female head joint; derivative precomputed headless female body mesh trims triangle indices only and preserves all 66 original rig bones and mesh skin weights, material and UVs. Original full-body mesh and independently calibrated ears remain reversible. Male original 82-bone rig unchanged. Strict modular head test and Godot/GTX1080Ti captures passed; full regression/publication and physical Android/Windows tests to be recorded separately. Details docs/modular-goblin-head-v0.3.226.md.

Local v226 isolated regression results: **12/12 targeted suites PASS** (4 initial suites + 8 rerun in isolated APPDATA), including old grip tests, creator v225 full male maps, v226 modular head and mobile equipment-square test. Logs: G:/ChatGPT Projects/Forests of Hell/Workflow Pipeline QA/v226_regression_*.log. Original GPU visuals captured on GTX1080Ti. Public release still requires independent CI/manifest verification.

CORRECTED v226 head extraction after visual review: user source GLB is FULL BODY (26,215 vertices). Actual first head selectable is skeleton-free plane-clipped `godot/assets/appearance/heads/female_goblin_head_only.glb` (4,140 verts / 4,586 triangles; 10,736,352B; SHA256 1fc72d45c55a4d2e0baca1448938976368851dea4d4102323960661535d7cf97). Every embedded PNG PBR payload preserved exactly, original user source GLB unchanged. Real GPU preview verifies no torso/arms in attached head, default neck lowered 0.045m. Peach body versus original olive head albedo color mismatch remains a visual limitation for non-green skin tones; first prototype is rigid, no invented skeleton. Source generation scripts/extract_goblin_head_v226.py. See docs/modular-goblin-head-v0.3.226.md.

## v0.3.227 ? Release pipeline watchdog and engine alignment (2026-11-29)

v0.3.227/code248: repaired Godot release workflow engine mismatch (CI 4.4.1 vs project 4.5.1), matching Linux 4.5.1 editor/export templates and editor settings path; import and all test commands now emit identifying markers and have explicit timeouts to prevent multi-hour silent stalls. No gameplay, asset, texture or skeleton changes. Exact stalled command in run 46318637249 could not be observed while running; this is a mitigation and diagnostic, not a proven root-cause cure. See docs/godot-ci-stall-v0.3.227.md.

## v0.3.228 ? Goblin head albedo matched to original female back (2026-11-30)

Female Goblin (Test) head now uses a derived 2048?2048 albedo based on actual rear-facing original female body skin UVs. From 2,597 torso-back samples the median baseline is RGB (240,159,114) vs old head RGB (146,128,62); softly feathered LAB skin-color correction preserves original eyes, mouth, pores and shading. The new image replaces ONLY the head instance base-color reference. Original head/body GLBs, normal/metallic/roughness textures, skeletons and all UVs remain untouched. Godot GUI front/back/side QA captured; neck seam remains a separate modeling issue. See docs/head-body-rear-palette-v0.3.228.md.

## v0.3.229 ? Android world-loading crash mitigation and diagnostics (2026-11-30)

v0.3.229/code250: On mobile, sequentially initialize original forest scenery, original ground-cover batches, then the original enemy spawner rather than overlapping heavy imported GLB/material loads during world entry. Original art and full enemy population unaffected. Persists local stage checkpoints and displays a previous incomplete stage in Android main menu. Eight isolated Godot 4.5.1 tests PASS. Android device crash root cause and successful handset result remain UNVERIFIED without device log. See docs/android-world-startup-v0.3.229.md.

## v0.3.230 ? Content verification and interrupted-download recovery (2026-11-30)

v0.3.230/code251: Removed repeat blocking SHA-256 scanning of about 2.06 GB of mounted downloadable content at each game launch. Previously verified assets now use a size/mtime proof saved per SHA; missing/stale proofs are hashed with cancellable 1 MiB streaming reads in a background thread and persisted after each pack. Resumed downloads (HTTP 206) and ignored Range responses (200) are processed off-main-thread, fully downloaded .part files are checksum-verified rather than discarded, and a persistent content startup checkpoint is shown after an interrupted boot. No original game models, PBR maps, bones, saved character settings, or content files are deleted. Actual Android native crash cause remains unconfirmed without logcat. See docs/content-scan-resume-v0.3.230.md.

## v0.3.231 - CI regression updated for staged hostile enemies (2026-11-30)

The v0.3.230 GitHub Actions run 46421531587 failed after successful Godot 4.5.1 import in its first lean_cast_smoke.gd test with LEAN_CAST_SMOKE_FAILED: Enemy goblin not using shared walk. The old world combat smoke assumed the retired Goblin Warrior and immediately initialized enemies, while the actual game now uses staged Android startup and original 66-bone female Hostile Adventurer NPCs with shared Movement_WalkMale_01_Standard, scimitar and layered attack. Updated only the test to use the normal spawner setup API when production mobile staging defers it, to validate the current hostile, skeleton/clip/weapon/layered animation/facing, and 2014 5e combat HP/AC/targeting; legacy Goblin Warrior Bestiary/unique axe animation still tested. 22 ordinary CI scripts and 16 strict/mobile scripts, 38/38 total, passed in isolated Windows Godot 4.5.1. No runtime game code or assets, skeletons, textures, UVs or animations changed. v0.3.231 code252 is pending GitHub CI Android/Windows release confirmation; the reported Android handset startup crash still requires real-device confirmation. Details: docs/ci-lean-cast-recovery-v0.3.231.md.

## v0.3.243
Use existing wide menu background on Android, 2014 5e stats/proficiencies for 37 weapons, equip-dependent melee dice/reach, +0/+1/+2/+3 hostile weapons with 75/20/4/1 rarity, green/blue/yellow runtime aura and persistent loot, camera-relative hit-edge flash and procedural placeholder impact sound. Explicit strict original PCK-reuse release gate. Computer-side enemy death animation and final SFX selection deferred.

## v0.3.244
Unified the landscape menu geometry on PC and Android with smaller responsive type/buttons; added 24m spatial chunk creation/unload/reload for deterministic forest scenery and collisions, chunk-filtered merged MultiMesh vegetation, and one clipped streamed terrain GPU draw batch. Retained 415 original object positions and 1666 full-quality vegetation placements, no original model/texture/skeleton edits. Release requires all 12 PCKs reused.

## v0.3.247 â€” body-matched head skin, adjustable eye and lip pigments

- Matched the 23 untextured race-head source families to the actual original male/female body back-skin albedo baselines (sample medians RGB female 240/159/114, male 253/184/146); retained existing race skin selector and original source textures, UVs, skeletons and bone maps unchanged.
- Added transparent, geometry-local facial pigment pass for eye whites, adjustable irises/pupils, and adjustable muted lips on race heads, with special source coordinate support for female Gith. Appearance > Eye Color and Appearance > Makeup contain saved live color pickers. Original textured female Goblin head keeps authored source eye/lip appearance untouched.
- Added 52-option race/head/gender PC+simulated-mobile color validation, updated legacy non-racial head/fur regression tests to ignore unrelated saved race selection, and preserved all existing appearance presets. GPU OpenGL3 visual comparisons and live eye/lip recolor verified; physical Android visual and production release remain unverified until CI completes. See docs/head-face-colors-v0.3.247.md.

## v0.3.248 â€” centered menu, scalp coverage and mobile scenery memory reduction

- Centered main-menu controls across the full landscape viewport on both PC and Android; removed positional override and expanded UI regression to assert actual center.
- Soft scalp-hair pigment on race-head surfaces fills bald patches under asymmetric supplied hairstyles. Original models, user hair settings, hair/face colors and rigs preserved. 52 race/head/gender tests cover on/off and recolor; detailed geometry refit remains future work.
- Phone streaming now keeps one active 24m chunk instead of allocating nine, two scenery jobs per frame instead of eight, with a small eviction ring. Tavern and original full-res 29-card animated campfire load only when approached and unload far away. Campfire GLB moved from script preload to runtime load. All 415 authored scenery jobs and 1,666 ground-cover placements retained, Windows unchanged.
- Added No Scenery and Scenery Only crash isolation modes in phone settings. Local PC and simulated mobile tests pass; physical-device stability requires confirmation. See docs/menu-hair-mobile-v0.3.248.md.

## v0.3.249 â€” CI jump physics-frame regression correction

- Fixed a headless CI smoke failure that attempted 20 character collision moves without advancing the physics engine. The test now checks actual ground contact after physics frames and still verifies original jump impulse and one-second cooldown. Production collision/gameplay unchanged. Seven local regression tests passed; see docs/jump-regression-v0.3.249.md.

## v0.3.250 â€” CI runtime checkpoint assertion correction

- Fixed old synthetic mobile diagnostic test that simulated four full elapsed seconds while expecting runtime telemetry to show exactly three. Updated the test's synthetic time to 3.2 seconds; real gameplay, world telemetry and saving are unchanged. Repeated checkpoint and mobile startup/performance tests pass locally. See docs/checkpoint-regression-v0.3.250.md.

## v0.3.251 â€” mobile AI/vegetation CPU budget

- Android-only optimization: distant invisible enemies now update AI/physics once every four frames with accumulated elapsed time; nearby enemy combat/animation remains full-rate and 2014 D&D stats/population/source assets are unchanged.
- Stream only the nearest ground-cover chunk on Android and avoid rebuilding its 40 source-variant GPU MultiMesh buffers for movement within the same chunk; full desktop ground cover remains unchanged.
- Add mobile CPU budget regression to release workflow and verify desktop/mobile gameplay, world startup, head and cover tests. This is a CPU/workload optimization; physical-phone performance must still be checked. See docs/mobile-cpu-budget-v0.3.251.md.


## v0.3.253 - Ultra Performance and complete initial Android loading

- Added opt-in Ultra Performance ~15% below Super Performance in rendering scale, visibility, ground-cover density and non-combat enemy animation cadence, retaining the original assets and enemies.
- Android loading overlay now waits for staged initial enemy spawning and three additional render frames; it no longer disappears when spawning is merely scheduled. Distant world chunks still stream later.
- Extended regression tests for five graphics presets, Ultra initial loading gate and density-proportional source preservation. See docs/ultra-performance-loading-v0.3.253.md.


## v0.3.254 â€” Fur on rigid race heads without covering eyes or lips

- Fix textureless race-head materials silently skipping the original fur shader and 3D shell layers. Fur follows the existing attached head without changing original geometry or rigging.
- Exclude eye and lip areas from both fur coating and raised shell layers with the head facial-color shader's local-space coordinates. Preserve independent eye and lip colors and allow fur on/off without stale layers.
- Add dedicated PC/Android head-fur regression tests and preserve original head meshes, textures and animations. See docs/race-head-fur-face-masking-v0.3.254.md.

## v0.3.255 â€” Level-one racial planning and Phase-1 rules foundation

- Recorded the fully accepted 17-family racial traits, all current subraces, shared action economy, NPC/monster division and ten-phase implementation plan (docs/racial-level1-approved-2026-12-01.md).
- Added a reusable racial_rules.gd profile for all 30 existing selectable race/subrace combinations: fixed ability bonuses, size, base movement, permanent proficiencies, languages, choice-dependent grants and trait metadata. Unselected feats and subrace choices remain intentionally pending.
- Wired selected player race into the 25/30/35-ft walking speed in real-time movement; NPC Hostile Adventurers now inherit chosen race base walking speed without overriding standard monster stat blocks. Shared weapon training reads the same racial profile; creator Race page displays informational racial stats and proficiencies.
- New racial_phase1_smoke.gd and targeted race/weapon/hostile/mobile regressions. Character-sheet ability allocation, magical traits, racial combat mechanics, Darkvision, rest, class leveling and Android device performance remain separate pending phases. No original meshes, rigs, textures or animations changed.


## 0.3.256 â€” 2026-12-01 â€” Rolled character abilities, racial choices and combat rules
Created rolled-only 4d6-drop-lowest character ability creator with unlimited full-set rerolls, six swappable assignments, proficiency/language/ability selections and persistent hero records. Integrated ability modifiers, class-level-one HP/save proficiencies, 13 damage types, basic racial resistance, armor AC and speed rules, temporary HP absorption, shared advantage/disadvantage, Halfling Lucky, and full inventory character sheet. Added 15-condition metadata and automated weapon type audit. Fixed Swiftstride overlapping DEX bonuses and Fire Beetle piercing bite. No art/rig/packs changed. Signed release and live Android tests pending verification. See docs/character-rules-v0.3.256.md.

## v0.3.257 â€” Conditions and general combat actions (2026-12-01)
- Implemented 15 condition effects/status metadata, per-source removal, timed expiration and repeat saves only when effect-specified; cumulative 2014 exhaustion and player save status.
- Added shared six-second action/reaction/bonus economy, hostile parity, grapple/escape/shove/prone, Dodge/Dash/Disengage, opportunity attack handling, concentration rules and General/Racial abilities HUD on PC and Android.
- Added player status icon/tooltips, racial save advantage hooks and v257 Godot regression gates. Advanced senses, spellcasting, active racial powers, full NPC persistence and real-phone QA remain pending. Details: docs/conditions-combat-v0.3.257.md.

## v0.3.259 â€” Character creator preview and controls
- Use the supplied 3D platform, scaled with character Height and Frame, with feet aligned to its standing surface.
- Reframe the full character when switching races and body models. Add a height ruler that tracks zoom and pan, and clickable slider ends that move by one step.
- Race portrait and neck-fit experiments are deferred to a later update.

## v0.3.260 ? 2026-12-02 ? World clock, gameplay speed, lighting/vision Phase 3
- New persistent Day 1 8AM clock with 1?/2?/3? gameplay time, six-second 5e actions (6/3/2 real seconds), uninterrupted movement/rendering and interruptible attack animations.
- Day/dusk/night, canopy shade, Darkvision/120-foot Superior Darkvision, sunlight sensitivity, physical sight/occlusion, enemy visibility/targeting and generic artificial-light rules. PC/mobile speed controls and waiting in pause menu.
- Android-compatible low-cost visual transitions and screen desaturation, separate mechanical illumination. Source rigs, full textures, content packs unchanged; hardware QA and fully localized grayscale, actual portable lighting/casting and rest recharge remain deferred.
- Phase 3 tests added to PC/mobile CI; details docs/world-clock-lighting-vision-v0.3.260.md.

## v0.3.261 â€” 2026-12-02 â€” Phase 4 core resting/recovery
- Added shared persisted 2014 D&D 5e rest/recharge logic: 1h short rests with individual Hit Dice rolls, 8h long rests, 4h qualified Elven Trance, once-per-24h long recovery, class-specific Hit Dice pools, exhaustion recovery and optional escalating sleep-deprivation saving throws.
- Added accessible Rest screen from existing Android and Windows game menu, existing ration consumption and half-gallon waterskin tracking, food/water exhaustion, and persistent current HP. Rest and survival use the existing clock and condition timers without hours of simulated rendering.
- Added focused Godot tests and CI hooks. No modified user skeleton, bone map, model, animation or source texture; incomplete water refill, encounter interruptions and per-class ability integrations remain explicitly deferred. Details docs/rest-recovery-phase4-v0.3.261.md.

## 2026-12-02 â€” passive racial audit (documentation only; no version bump)
Audited source-level implementation against approved level-one racial roster, confirmed four pre-existing Godot smoke scripts pass, and documented connected/partial/catalog-only racial traits. No gameplay, assets, release or updater changes. docs/racial-passive-audit-2026-12-02.md.

## 2026-12-02 â€” Documentation-only master plan consolidation
Created `MASTER_DEVELOPMENT_PLAN.md` to preserve previously approved core mechanics across conversations; added mandatory consultation to AGENTS and updated handoff/roadmap/status/decisions/issues/test checklist. Previously approved racial spellcasting is no longer scheduled for redundant re-planning. No game release/version change, assets, scripts or gameplay modifications; no binary publication required.
## 2026-12-02 â€” v0.3.262 Phase-5 stealth/Perception foundation (SOURCE CANDIDATE)
Confirmed remote main remained v0.3.261 before coding; original user-reported Phase-5 implementation was not present there. Added stealth_rules.gd and live world/NPC Hide, Search, passive Perception, hearing/awareness, last-known-location response, Hidden status and saved Stealth roll. New Godot rules and simulated Android/Windows world tests plus existing regressions; CI wired to run both new tests. This is **partial Phase 5**: surprise and Bugbear Surprise Attack are not complete, full racial Hide cases and advanced AI/awareness UI deferred. Scoped logic/scripts only; user art, skeletons, bone maps, textures/materials, animations and external packs untouched. Candidate version 0.3.262/code283; production signing, release ZIP/APK, update manifests, device performance and real phone tests require independent verification. Details: docs/stealth-perception-v0.3.262.md.

## 2026-12-02 â€” Build 1 class creator (v0.3.263 candidate; tested locally, publication pending)
Selectable Fighter, Wizard and War Cleric level-one identities, Soldier/Sage/Acolyte backgrounds, class/racial/background skills, duplicate handling, starting gear, generation-specific save keys and one-time gear grants. New catalog-only spellbook/pouch/focus; no GLB, skeleton, bone map or texture changes. Tests: BUILD1_CLASSES_CREATOR_INVENTORY_PASS isolated, CHARACTER_RUNTIME_V256_OK, REST_WORLD_V261_SMOKE_PASS, STEALTH_WORLD_V262_PASS, character rules/inventory tab checks. Combat-class abilities and spell effects remain deferred Builds 2-5. Physical Android/Windows checks and release verification pending. Important: early tests overwrote Windows Godot local test hero.cfg and inventory_v1.json; current state backed up .build1-private-save-backup, exact prior save unrecoverable from verified sources; subsequent tests isolated. See docs/class-creator-build1-v0.3.263.md.

## 2026-12-02 v0.3.263 production CI failure and test-only repair
Workflow run 46960985889 failed in import-and-export test stage on
es://tests/inventory_v219_smoke.gd line 14, after class candidate suites passed. The historical v219 test wrongly assumed a Longsword exists in every player inventory, contradicting approved class-specific starting equipment. Updated only the test to assert 15 slots/four tabs, source item path, missing-image marker and item-model-holder independently of owned inventory. Reran on Stormfather Godot 4.5.1 isolated APPDATA/LOCALAPPDATA: inventory_v219_smoke.gd, uild1_creator_inventory_v263_smoke.gd, inventory_tabs_smoke.gd all passed in PC and simulated mobile (6/6, correct markers, exit0). Dummy-renderer warnings remain unrelated. No gameplay, assets, original skeletons, bone maps, textures, saves or version bump. Production workflow rerun and signed assets pending new commit; do not claim release verified.

## 2026-12-02 â€” v0.3.263 CI toolchain timeout and Blender portable recovery
GitHub production run 46966785154 for commit 4fe17a3 failed at Install Godot and Blender before any Godot game tests, after 35-minute step timeout, while Ubuntu 24.04 apt fetched Blender's large dependency tree. This is separate from the earlier inventory regression fixed in 4fe17a3. Updated .github/workflows/godot-android.yml to use the Blender Foundation official pinned 4.5.17 Linux portable archive verified using published SHA-256 and cached via actions/cache. Godot 4.5.1, game assets, skeletons, full bone maps, textures, Android signing and gameplay unchanged. Git diff --check and Git Bash syntax validation PASS. Full new CI, exports, signed installers, release and updater verification PENDING until GitHub success. Version still 0.3.263/code284. Run https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/actions/runs/46966785154.

## v0.3.264 Fighter Build 2
Second Wind and five Fighting Styles source-connected. User approved deferring Protection pending an allied combat target. See docs/fighter-build2-v0.3.264.md for scope and verification.

## v0.3.265 â€” Level-one Wizard and War Cleric
Shared spellcasting, preparation, slots, targeting, concentration, rituals and recovery are connected. Wizard spellbook and Arcane Recovery, plus War Cleric domain spells and War Priest, are available in the forest. All 41 in-scope catalog entries have gameplay paths. The 50 gp diamond and holy water are forest corpse loot. Spare the Dying is deferred until downed allies exist. See docs/spellcasting-v0.3.265.md for the current world boundaries and verification.

## 2026-12-03 - v0.3.267 universal Android touch scrolling (source candidate)
Approved universal touch usability for every ScrollContainer without per-screen patches. New touch_scroll_ui.gd policy runs from existing DesktopFullscreen autoload only on real mobile, watches dynamically added scrollbars/buttons, enables native touch-swipe passthrough with 8px drag deadzone, visible wide bronze/gold vertical grabbers, narrower horizontal strip bars that do not crop thumbnails. PC controls, existing UI artwork, game mechanics, skeletons, bone maps, textures, animations and content packs unchanged. Local isolated Godot 4.5.1 strict touch_scroll_universal_v267, touch_scroll_creator_v267 and touch_scroll_menu_inventory_v267 tests PASS, plus existing inventory tabs, unified menus and character runtime PASS. Headless synthetic finger drag could not verify actual Android gesture, so physical handset swipe/tap/slider testing is PENDING. Separate legacy creator_platform_v259 test fails locally on pre-existing model standing-plane and Goliath auto-framing despite no platform/camera changes; retain standard CI gate. Source/test scope docs/mobile-universal-touch-scroll-v0.3.267.md. Version 0.3.267/code288; CI, APK/Windows ZIP, updater manifests and installed device still PENDING until verification.

## 2026-12-03 â€” v0.3.268 alignment profile import/export (source candidate)
User-requested universal phone-to-PC alignment transfer implemented as a new main menu/Fitting Room Alignment Profiles screen, checksummed JSON schema 1, native FileDialog Save/Open JSON on Android (Android 10+ where native file provider supports it) and desktop, Android ACTION_SEND JSON-text share sheet, and clipboard copy/paste fallback. Includes original typed appearance.cfg (gender/race/style head/hair/beard/ears), weapon_fits.cfg (variant/hand/clip transforms, speed, grip), weapon_grip_anchors.cfg and equipment_fitting_presets.cfg; no user saves/inventory/quest progress, models, skeletons, bone maps, animations, materials or textures are exported or altered. Validates schema/hash/types/sizes; explicit import confirmation, unique dated backup of all files being overwritten and restoration on write failure. Import only affects current device, release defaults require review after user transfers exported profile. Local isolated strict export/import, compact-landscape layout and legacy menu/fitting/creator tests PASS; verified read-only export against copies of all four existing development fitting files. Physical Android native picker/share/clipboard behavior NOT VERIFIED, and full signed CI and updater manifests PENDING. Full handoff docs/alignment-profile-transfer-v0.3.268.md. v0.3.268/code289; no content-pack replacements.

## 2026-12-03 â€” v0.3.269 textured Goblin skin/body palette repair (candidate)
User-supplied Android screenshot showed olive Goblin head with peach torso; choosing race/Appearance skin color did not visibly recolor. Source code adds clickable RaceSkinSlot0-5 swatches, retains Appearance custom skin ColorPicker; uses existing skin-marking pass as a conditional skin-only recolor on original 28-bone quad body + supplied full-resolution textured Goblin head (separately calibrated peach/olive UV atlas references, original eye/clothing masks). Preserves PBR albedo/normal/metallic/roughness, supplied GLBs, complete 28/66/82-bone original skeleton maps, hairstyles, animations, fur/pattern for other races. No assets changed. Local isolated strict UI/swatches/persistence, original quad GLTF, and full female/male runtime material/bone test PASS; old wrist/pattern/fur/face/head tests PASS. Legacy ear_appearance and appearance_v214_ui old assertion checks predate 28-bone quad/updated creator and fail in a clean profile; neither is a production gate. Physical Android pixel match, CI Android/Windows signed export, release/updater verification PENDING. Details docs/goblin-skin-tone-v0.3.269.md. VersionName 0.3.269, code290.

## 2026-12-03 - v0.3.271 source candidate: lightweight combat test arena and rigid Leather Armor
Approved: a dedicated main-menu Mobile Combat Test Arena (40m procedural 64x64 textured floor, four collision boundaries, one fixed shadowless sun, 3 existing full-quality respawning humanoid enemies, no forest terrain/cover/scenery) sharing current attack, animation, spellcasting, mobile HUD and equipment code. Android does not prefetch forest assets at menu; normal forest prefetch still occurs on forest entry. First Leather placeholder: seven minimal rigid mesh parts attached directly to existing, fully preserved supplied 28/66/82 bone rigs; no skeleton invented or edited, all original bone maps and texture resolutions intact. Older skinned 66/84-bone leather assets are not falsely remapped to the 28-bone quad rigs. Equipped real Leather works with existing AC, while arena's toggle is VISUAL ONLY with no inventory or AC effects. Arena combat HP/rest/clock/quest state cannot overwrite forest saves. Tested: ARMOR_RIG_AUDIT_PASS, LEATHER_PLACEHOLDER_V271_OK, MOBILE_COMBAT_ARENA_V271_OK (PC/mobile simulation), existing rest/stealth/character/inventory/menu regressions, plus actual rendered 960x540 OpenGL Leather preview inspected. CI tests added. Fixes unrelated baseline HUD indentation compile issue. Physical Android performance/touch and final signed build, APK, Windows ZIP and updater manifest still unverified. Full evidence: docs/mobile-combat-test-arena-leather-v0.3.271.md. Version 0.3.271/code292. No existing GLB, textures, PBR, animations or bone maps changed.

## 2026-12-03 â€” v0.3.271 CI music/compact installer repair (source-tested; release pending)
v0.3.271 CI repair candidate (same versionCode 292): fixed fresh Godot/Linux music-import preload failure, downstream HUD compilation failure and compact installer music inclusion. Source tests and a locally exported Windows PCK music playback test pass; production APK/Windows release and updater verification are NOT complete. Original audio source bytes unchanged. Details docs/ci-audio-import-compact-export-v271.md.

## 2026-12-03 â€” v0.3.272 source hotfix: reuse cached packs, no re-download
v0.3.272 / code293 SOURCE-READY: hotfix source content reuse after v0.3.271 mistakenly invalidated every original content pack due to installer-only music inclusion. Preserve exact old packs already on devices, not a 2GB download; add strict 12-pack release gate. Source/local tests pass, signed published APK/PC ZIP and phone verification pending. docs/restore-content-cache-v0.3.272.md.

## 2026-12-03 â€” v0.3.273 medium/heavy placeholders and Wisdom Robe
v0.3.273/code294 SOURCE CHANGE: medium Chain Shirt and heavy Chain Mail low-poly rigid armor previews, new Robe of Wisdom +2 equipped Wisdom score (custom), visual fitting/actual gear grants in dedicated mobile combat zone, inventory live WIS stat refresh, three enemy armor cosmetic samples. Existing 2014 armor/cleric abilities preserved. Tests pass locally; signed GitHub release, updater manifests and phone remain to be verified. No original asset or cache pack changes. docs/outfit-placeholders-v0.3.273.md.


## 2026-12-03 â€” v0.3.274 Batch 1 and head fit presets

Add named reusable head alignment presets. Audit high-cost models and textures. Reverify existing shared spellcasting before later class batches. Version 0.3.274/code295 published and verified. See docs/batch1-head-fits-asset-audit-v0.3.274.md.


## 2026-12-03 â€” v0.3.275 shared casting

v0.3.275/code296 adds equipped casting materials, spellbook assignments, targeting previews, slot selection, reaction preferences and an interruptible extended-cast path. The level-one spell roster is retained. See docs/batch1-shared-spellcasting-v0.3.275.md.


## v0.3.275 hostile roster update

Remove the male hostile from the forest and combat arena. Use the existing female hostile for that encounter slot and preserve the original fitting assets. Published Android and Windows builds and updater detection verified. All twelve previous asset-pack references preserved.

## v0.3.276 (2026-12-03) â€” Character creator navigation hotfix candidate
- Rework Proficiencies entry to reveal first missing required racial, class or background choice rather than an already completed category; add left menu selection counts and a right-panel category picker.
- Reopen skill selection slots made invalid by racial overlap; discard invalidated background replacement selections; identify missing category on Finish redirect.
- Add isolated smoke tests to Windows/mobile CI; retain original D&D validation and all assets/cached content packs. Local assertions pass; final signed release/device verification pending.

## v0.3.276 â€” Verified release (2026-12-04 UTC)
Android and Windows build 297 published. The character creator navigation hotfix and its regression tests passed CI. Both updater manifests and unchanged content pack references were verified. Physical device validation remains pending.

## v0.3.277 (2026-12-04) â€” generic connected forest ground (publication candidate)

- Replaces active imported forest-floor tiles and 40-variant ground-cover runtime with six user-requested generic five-foot biomes: grass, dirt, leaves, moss, mud and rocks; full 47-connected-pattern PNG sheets for each.
- Complete 146x146 terrain map, six-material atlas with warped continuous blending, streamed mesh unchanged, original scenery placements retained; legacy high-quality assets archived unchanged and not instanced at runtime.
- Fixes stale diagnostic smoke assertions and migrates world/phone tests to six-material runtime. Godot 4.5.1 PC/simulated Android local passes; signed publishing, updater verification and physical Android visual performance pending.

- Follow-up regression repair: migrated the mobile CPU-budget test off obsolete imported ground-cover batching to assert six terrain types, the bounded streamed ground buffer and unchanged enemy AI cadence; local Android simulation passed.


## Unreleased local preview â€” 2026-12-04 (NOT a published version)
PC minimal gameplay HUD prototype following approved time/action/bonus/movement/HP/mana reference; standalone main menu `Testing Branch Room`; isolated level-one Human Cleric with Sacred Flame; precisely one hostile adventurer initially nine meters away, no replacement spawning; Android HUD unchanged. Local PC Godot integration, menu, and simulated Android HUD regressions passed; visual playtest and full mana-resource conversion pending. No version bump, commit, push, or GitHub publication.


## Unreleased local review â€” 2026-12-04 new minimal inventory
New 12-equipment-slot PC inventory mockup as user provided, I key, accessible in preset Cleric Testing Branch Room, 6 character stats, front 3D character portrait, 10x5 storage tiles with category tabs and old ownership data, existing combat HUD clock/health/mana. Equipment keys migrated Neck to Accessory and Wrists to Hands where possible; Secondary no longer equippable but its item remains owned. Old 12-key Android inventory remains functional. Actions header reserved for subsequent approved design. Local headless + GPU + pause integration tests passed; visual approval and release still pending. No release number advanced.


## Unreleased local preview â€” 2026-12-04 inventory free camera
Inventory 3D preview now supports independent camera orbit with mouse drag, pan with right/Shift drag, orthographic wheel zoom and middle reset. Model stays fixed; 12 slots remain. Local automated and GPU screenshot checks passed; no public build.


## Unreleased LOCAL PREVIEW â€” 2026-12-04 Actions screen and active weapon
In-game I > Actions opens a 14-slot combat action grid and matching Bonus Actions list with user hover-bound 0â€“9 shortcuts and persistent per-ability Casting Type dropdown (Instant/Hold/Tactical). Weapon Attack is an ordinary action alongside spells; test-room level1 Cleric now carries supplied mace model and a leather armor preview and Sacred Flame, default 1/2 selection. Actual HUD shows model preview for weapon, spell icon otherwise. Pause/freeze/camera/reticle implemented for Hold/Tactical with explicit confirm/cancel. Removed level1 slot resource in favor of real mana spend, atomic N-point costs; original saved slot pool migrates to mana. Local tests and real GPU preview passed, broader regressions and physical visuals pending. No version, commit, build or release.


## 2026-12-04 Unreleased local â€” Sacred Flame fight-ready demo
Sacred Flame now has actual character casting animation, glowing descending golden flame model, impact, chime, damage/save feedback and 2014-rule damage (1d8 radiant vs Dexterity save, 60 feet, no mana). Cast using Instant, Hold or Tactical; invalid target/cancel costs nothing. The single opponent pursues and attacks; ESC can restart the practice fight. Rendered NVIDIA GPU scene and gameplay integration verified; no GitHub commit/build or public release.


## 2026-12-04 Unreleased local â€” reference-style PC loot UI
Added original black-and-gold corpse looting panel with 6x3 slots, selectable items, inventory-icon previews, weapon details and Take All/Close buttons while clock/combat HUD remain visible. Connected one-time transfers to actual corpse loot, preserved Android dialog. Isolated testing room now retains grabbed items for current session only; replay resets them. PC NVIDIA GPU and loot regression tests passed. No commit/build/publish.


## 2026-12-04 Unreleased LOCAL PREVIEW â€” Pause menu reference
New PC-only black/gold clipped pause screen matches user reference with Resume, 1x/2x/3x, Settings, Return To Hub (currently unavailable), Return To Main Menu. Pause freezes game while accepting mouse and Escape; speed choice persists using existing rules. Settings lets user mute/unmute globally and reach older Rest/Wait/developer controls without clutter. Android untouched. Previous weapon-damage display request implemented as numeric ranges (1d10 -> 1-10, 2d6 -> 2-12) while underlying rolls are unchanged. Functional QA, responsive layouts and GPU screenshot passed; stale older PC HUD test still needs update; no commit, build or release.

## 2026-12-04 â€” Armor Fitting Room update
Unreleased local developer-only Armor Fitting Room; no gameplay, version, commit or publication change.
2026-12-04 â€” Armor Fitting Room LOCAL TEST READY; REVIEW PENDING. Created godot/armor_fitting_room.gd and armor_fitting_room.tscn, using the existing female Valkyrie skinned preview GLB with all eight armor meshes and original complete 28-bone rig. UI supports independent XYZ positions, XYZ rotations and XYZ scaling with sliders and exact numeric fields, optional paired-piece mirroring, single-piece visibility, body toggle, Rest/Walking/Running playback, timeline, camera orbit/pan/zoom, Reset Piece/All, and validated JSON Save Fitting/Load Saved. Dedicated launch path G:/ChatGPT Projects/Forests of Hell/Launch Armor Fitting Room.cmd; old Valkyrie launcher points here too. Review save: G:/ChatGPT Projects/Forests of Hell/Leather Armor Extraction Review/Female Original UV Armor Fitting Review/armor_fit_adjustments.json; schema includes all 28 original bone names and eight sets of 9-axis offsets, approval_state review_only. Test evidence: armor_fitting_room_local_smoke.gd pass exit0 (independent editing, mirror, resetting, both user:// and absolute JSON save-load); 1280x720 + 1600x900 real GTX1080Ti OpenGL screenshots pass; helmet moved while Walking GPU screenshot pass; legacy weapon fitting room and fitting presets regression pass (presets test emits inherited shutdown RID warnings). Original user skeleton files, bone maps, texture PNGs, animation clips and game saves remain unchanged; no gameplay equipment integrated, no user fit approval, no release/version bump or commit. The reusable tool currently registers only one Valkyrie source outfit. Known visual fitting issues include toes visible under boots and thigh/torso clipping; slider offsets alone may not fix all weight/mesh errors. User review required before production integration.


## v0.3.278 (build 299) â€” 2026-12-05 â€” Publishing candidate
- Consolidates locally tested PC minimal HUD, 12 equipment slots/50-item backpack/portrait camera, Actions & Bonus Actions, per-action casting controls and bindings, Sacred Flame Cleric test fight, corpse loot, PC pause menu, and numeric min-max damage strings; Android layout preserved.
- Desktop Godot source launcher no longer runs the public binary auto-update check; packaged Windows auto-update remains active.
- Fixes outdated PC regression test expectations for new minimal HUD and inventory. Armor fitting candidate and large local GLBs deliberately excluded. Release status is unverified until GitHub CI, APK, Windows ZIP and manifests are checked.

### v0.3.278 build 299 CI repair â€” 2026-12-05
The first push b521260 passed Godot import and all CI runtime regressions but failed step Export downloadable content packs and compact installers at scripts/test_project_fingerprint_stability_v242.py (AssertionError: Display-only changes incorrectly invalidated historical content). Godot editor had inserted default config/features=PackedStringArray("4.5") into project.godot. Fingerprint canonicalizer now treats this exact implicit Godot 4.5 default as unchanged while still invalidating any custom/changed features and rendering/import configuration. Local fingerprint stability and v272 source fingerprints passed. Retry same version; APK/PC ZIP verification pending.

### v0.3.278 build 299 â€” RELEASE VERIFIED 2026-12-05
GitHub Actions workflow 47544511561 completed SUCCESS on main commit 4e32a3938496d6afa816d5eeef51454f5b3525ab. GitHub release v0.3.278 published with signed Android-DnD-Roguelike.apk (120092965 bytes), Windows x64 ZIP (127831693 bytes), Android update.json, Windows windows-update.json, both content manifests and content-source-fingerprints. VersionCode 299/versionName 0.3.278 and APK/ZIP hashes match their respective published updater manifests. All six historical PCK references for each platform preserve the prior v0.3.277 URLs, SHA256 and sizes; no large content redownload required by manifest change. Physical device update remains unverified.

## 2026-12-06 Local menu [LOCAL_MENU_DEC06]
Unreleased local menu UI and nav refactor. No gameplay, asset or published release change.
Local-only simplified main menu, December 6, 2026. Main screen: New Character, Enter Hub, Mobile Combat Arena, Settings. Four labels specified despite request saying five; fifth not invented. Settings includes Dev Menu, Performance (5 existing Android presets), persistent volume toggle, Check for Updates and version. Dev Menu includes fitting rooms, testing room, animation labs, bestiary, alignment and diagnostics. Hub is not yet implemented: button shows honest under-construction notice. Uses dark/gold minimal UI. Original game textures, skeletons, bone maps, animations and terrain preserved unchanged. No version bump, commit, push, APK or release. Godot 4.5.1 local menu and developer tests exit0; three real GPU capture saves succeed; existing shutdown ObjectDB warning persists. Source preview launcher in G:/ChatGPT Projects/Forests of Hell/Menu Local Preview. Windows standalone export-debug blocked by missing 4.5.1 templates, PCK attempt pending. Full device and integration tests remain.

## 2026-12-06 â€” Local Windows preview verified [LOCAL_MENU_PACK_VERIFIED_2026_12_06]
Godot 4.5.1 export-pack Windows Desktop succeeded with PACK_EXIT=0; preview PCK size 2969145606 bytes. Existing local Windows PC runtime confirmed Godot 4.5.1.stable.official.f62fdbde1 and copied, unchanged, under the matching name Forests-of-Hell-Menu-Preview.exe. Preview package headless startup PASS exit0; packaged main-menu smoke PASS exit0 with exact four menu labels, Settings/dev/performance and displayed Version 0.3.279 (local) when run from the preview folder with adjacent version.properties. Packaged runner is G:/ChatGPT Projects/Forests of Hell/Menu Local Preview/Launch Local Main Menu.cmd (isolated settings; sets working directory); Launch Live Source.cmd is separate live-source fallback. GPU image files Main Menu.png, Settings.png and Dev Menu.png saved and visually reviewed. This is a local PCK + matching unmodified PC runtime, NOT a signed or published release, and not the conventional export-debug output (Godot 4.5.1 export templates absent). Pre-existing shutdown ObjectDB warning persists, Android/hub/device testing not performed. No commit, version bump or GitHub push.

## 2026-12-06 â€” First fenced hub prototype [HUB_V1_LOCAL_2026_12_06]
UNRELEASED LOCAL: New bounded 609.6m-square hub scene with generated grass/dirt, 1600-instanced modular wooden fence and four boundary colliders; blacksmith shelter and house, Ironhide Minotaur looping source hammer attack at anvil with original two-handed maul; Vaelith with supplied Mindcrystal Staff. Enter Hub now loads real hub scene. Introduced clean standalone Windows preview excluding legacy asset library and scripts to build it reproducibly. No version bump, commit, push, APK or public release.
See docs/hub-v1-local-prototype-2026-12-06.md for asset provenance, fidelity flags, source/derived dimensions, scene wiring, measured strike alignment, screenshots, tests and unresolved cleanup.

## 2026-12-06 â€” Gnome playable hub preview [GNOME_HUB_WALK_LOCAL_2026_12_06]
LOCAL UNPUBLISHED: rotated blacksmith workshop 90Â° clockwise; added generated dirt square beneath. Added controllable Unknown Gnome to hub with original Walking/Running animation, preserved 28 bones, capsule collision, following camera, free-camera toggle and basic touch dragging. Rebuilt lean standalone PC hub preview with only seven required original models. No public version bump, commit or release.

## 2026-12-06 â€” Predefined Unknown Shifter [UNKNOWN_SHIFTER_MONK_LOCAL_2026_12_06]
UNRELEASED LOCAL: Unknown Shifter predefined Longtooth Monk Hermit origin, adjustable scores, Shifting + bite + Martial Arts and exclusive passive, bare 5GP inventory, save/restore, real-world combat integration, playable hub switch; original rig and source clips preserved.
Source-connected local-only Unknown Shifter (Longtooth Shifter / Monk / Hermit), level1: approved base scores [12,15,13,8,14,10], character-specific adjusted scores [13,17,13,8,14,10]; HP9, unarmored AC15, proficiency+2, unarmed+5, DEX initiative+3, speed30ft, darkvision60, no mana, no initial gear or armor, 5 GP. Class skills Insight/Religion, racial Intimidation, background Medicine/Survival, saves STR/DEX, tools Woodcarver's Tools/Herbalism Kit, languages Common/Sylvan. Unique passive 'Tamed The Beast Within' with user-approved description; identity/history/alignment withheld. Explicit final ability table conflicts generic 2019 Longtooth +2 STR/+1 DEX in racial_rules; implemented this origin's +1 STR/+2 DEX override without altering generic racial rules. Adjustable scores recompute derived properties.
New godot/predefined_shifter.gd, modified character_profile.gd, inventory_data.gd, combat_action_catalog.gd, origin_character_select.gd, world.gd and hub_v1.gd. Origin path Raceâ†’Longtoothâ†’Monkâ†’Hermitâ†’Abilities skips Wizard spells and cantrips; source Shifter 28-bone GLB and all 11 source animations retained. Creator saves user://hero.cfg with one-shot backup of prior hero under previous_character_backups; then enters hub. Hub starts Shifter from saved origin or Gnome fallback, offers switch Gnome/Shifter, uses original Idle_03/Walking/Running. Full-world Shifter combat uses original compatible Punch_Combo source, no new skeleton or transformed model; Monk eligible 1d4 strike + independent 1d4 bonus; shifted bite replaces unarmed bonus, 1d6 piercing; shared 6s action/bonus timers, original game-speed clock; Shifting 60 game seconds, 1/rest, level+CON modifier temporary HP, absorption, status icon, voluntary end. No shifted visual model. Inventory correctly initializes bare 5GP on new generation, leaves slots available.
Tests local: unknown_shifter_rules_local PASS exit0 for scores/AC/HP/proficiency/martial dice/bite/temp HP/short rest; unknown_shifter_origin_local PASS exit0 steps and 28 original bone map/hierarchy/rest, all eleven source clips and dynamic attack; unknown_shifter_runtime_local PASS exit0 actual world Monk/AC15/HP9/action rows/28-bone source Punch_Combo; unknown_shifter_persistence_local PASS exit0 in separate user dir with empty inventory/5GP, temp HP absorption, saved Shifting and recharge after short rest; unknown_shifter_attack_local PASS exit0 primary+5 1d4+3 and shifted 1d6+3 bite, shared bonus timer; hub_shifter_local PASS exit0 28 original bones, original Idle/Walk/Run, 30ft/6second movement, switching back to Gnome. Actual enemy damage path is wired via enemy_spawner.damage_target but complete interactive combat versus spawned opponents remains to be manually verified. Graphical hub Shifter screenshots saved 1600x900 with code0 and visually reviewed. Previous headless GPU/resource leak warnings persist after successful tests. Clean lean preview 8 original models and 27 unresized lossless image imports, Godot editor parse/reimport exit0, Windows export-pack exit0, existing matching Godot 4.5.1 runtime headless startup exit0; ~127 MB PCK.
Status: LOCALLY IMPLEMENTED & TARGETED TESTED, not public release or signed Android APK. No commit, version bump or push; public 0.3.279/build300 unchanged. Remaining: physical Windows manual playthrough, Android real device controls/performance, full enemy target hit/damage visual QA, complete save-reload via full game/forest (test config persistence and world creation done), equipment compatibility with future gear, ability cooldown/status UI on device, and bespoke shifted model. Do not invent missing visuals or lore.

## 2026-12-06 - Integrated full Windows local build [FULL_INTEGRATED_WINDOWS_LOCAL_2026_12_06]
UNRELEASED LOCAL WINDOWS TEST: one packaged full Godot 4.5.1 game with main menu, both complete predefined character flows and save-to-play hub; Gnome Wizard choices now save directly from origin selector; prior active hero archived before replacement. Local packaged file: G:/ChatGPT Projects/Forests of Hell/Hub Prototype/Full Integrated Local Test/Forests-of-Hell-Full-Test.exe (96,584,192 bytes), matching Forests-of-Hell-Full-Test.pck (3,059,974,166 bytes; SHA256 51f1149c68a9906a8c527b090d08384f0875f517979b564695c9aa8802a2ea47). User launcher: G:/ChatGPT Projects/Forests of Hell/Play Full Local Test.cmd; direct launcher: G:/ChatGPT Projects/Forests of Hell/Hub Prototype/Full Integrated Local Test/Play Forests of Hell - Full Local Test.cmd. Godot 4.5.1 Windows export templates unavailable; fresh --export-pack succeeded, paired with known, unchanged 4.5.1 Windows runtime. This is a local Windows-only test build: no commit, push, version increment or public release. Version remains 0.3.279/code300 at baseline commit 175b993 (dirty local working tree). Existing full model/weapon assets are in this *full* PCK; the separate 127 MB clean hub preview still excludes them. The preview is not the requested integrated full game. Hub is currently free character movement with blacksmith prototype; detailed NPC interactions, in-hub inventory/combat and other production campaign functions remain deferred.

## 2026-12-06 - Restore original world gameplay for hub [RESTORE_ORIGINAL_WORLD_HUB_2026_12_06]
LOCAL UNPUBLISHED FIX: restored original game world controller/HUD/camera for the blacksmith hub, replaced previous incorrect prototype gameplay route, full Windows local package built and validated. Original gameplay restored: Main Menu and character creation now enter world_hub.tscn using original world.gd. The previous separate hub_v1.gd controller, isometric ortho camera, HUD and character pawn are not instantiated. hub_v1.tscn is environment-only, retaining 400x400 tile terrain, blacksmith house/shelter, perimeter fence, Minotaur maul/anvil and Vaelith staff. Existing native world.gd camera, PC controls, HUD, player movement, inventory, actions, clock and pause remain authoritative. Both predefined Gnome Wizard and Shifter Monk native 28-bone source GLBs/animations load without modified original rigs, maps, materials or textures. Gnome and Shifter 5GP empty inventories initialize without affecting old characters. Standalone full Windows corrected EXE+PCK is at G:\ChatGPT Projects\Forests of Hell\Hub Prototype\Restored Gameplay Test. Alias: G:\ChatGPT Projects\Forests of Hell\Play Full Local Test.cmd. No commit, push, public release or version bump.

## 2026-12-06 â€” Hub sizes, existing Vae idle, Gnome equipment [HUB_SCALE_VAE_IDLE_GNOME_EQUIPMENT_LOCAL_2026_12_06]
UNRELEASED LOCAL UPDATE: enlarged smithy/house by user-specified 1m/2m, Vaelith uses existing retargeted idle,
supplied original staff moved to Gnome equipment, inventory portrait now matches saved character and item. LOCAL
IMPLEMENTED/TESTED (Windows source; no GitHub push): blacksmith workshop original 4.000m max span uniformly
enlarged to 5.000m (scale 1.25), blacksmith house original 4.600m max span uniformly enlarged to 6.600m (scale
6.6/4.6); associated static colliders and shop dirt pad adjusted. Neither raw FBX/ZIP/GLB nor textures modified.
Vaelith (original user-supplied 28-bone GLB, human form) uses an EXISTING Shifter-source Idle_03 animation,
retargeted through the existing origin_idle_retarget.gd 28-bone name/hierarchy/rest-aware mapping. The original
Vaelith Walking/Running/Skating and source Shifter Idle_03/Idle_10/Idle_4 clips remain untouched. No new animation
or new skeleton. Removed wrongly attached Mindcrystal Staff from Vaelith; the user-supplied original staff is now
the predefined Gnome Wizard's one physical starting item, equipped in Main Hand and instanced at the Gnome original
mixamorig_RightHand source bone. Staff item ID mindcrystal_staff uses standard 2014 quarterstaff mechanics (1d6
bludgeoning, versatile 1d8, 4 lb, no added magical effects); original mesh/UV/PBR textures remain unchanged. To
maintain upright mesh orientation, original 2499 staff vertices were inspected; source shaft principal axis was
measured 29.3 degrees from model Y. The source-bone rest orientation and original model diagonal are corrected via
child-node transform only. Existing local Gnome saves get one nonduplicating staff grant with a persistent marker.
New Gnome saves start with exactly one Mindcrystal Staff + 5 GP; Shifter Longtooth Monk remains unarmed, no
armor/shield, cosmetic garments only, 5 GP. The class/tool proficiencies do NOT create physical tool items
automatically. Both existing PC minimal_inventory_screen.gd and phone inventory_screen.gd use the saved original
Gnome or Shifter source GLB (28-bone rigs, all original clips/maps/skins preserved), not the old white human
mannequin. The equipped Gnome staff is visible on player model and inventory portrait, and inventory item icons now
render its original 3D asset instead of a missing-model symbol. Existing world.gd camera, HUD, player interactions,
actions, combat and UI architecture remain unchanged.

## 2026-12-06 â€” Hub equipment full local Windows package [HUB_EQUIPMENT_PACKAGE_VERIFIED_2026_12_06]
Local complete Windows EXE+PCK packaged and verified: G:\ChatGPT Projects\Forests of Hell\Hub Prototype\Restored Gameplay Test\Forests-of-Hell-Equipment-Test.exe paired with G:\ChatGPT Projects\Forests of Hell\Hub Prototype\Restored Gameplay Test\Forests-of-Hell-Equipment-Test.pck (3059998611 bytes; SHA256 a283678db3c9d52ea2fc10953b3b15de42191ebf60d5f9fdd6a493b7cc4e51f0). The existing launcher at G:/ChatGPT Projects/Forests of Hell/Play Full Local Test.cmd now opens this latest package; per-user isolated APPDATA/LOCALAPPDATA preserved from previous Restored Gameplay Test (test save data intact). Both scripted Gnome and Shifter selected-origin routes reach and reload the native world hub with assertions PASS. Shifter packaged headless harness exited0; Gnome harness reached PASS then encountered known Godot shutdown access violation -1073741819, reported as a QA caveat, not concealed. Real packaged graphical menu, Gnome hub and Shifter hub each ran and exited0. Godot GL resource leak warnings remain inherited. Manual extended Windows and Android testing not done. No commit, push, signed APK/PC release or public version change.

## 2026-12-06 - Unknown Assimar and merchant farm [AASIMAR_MERCHANT_COW_PASTURE_LOCAL_2026_12_06]

UNRELEASED LOCAL: selector Jane replaced by Unknown Assimar placeholder with original sword slash preview; west merchant house, 3 cows in fenced southwest pasture, original hay wagon beside it. Unknown Assimar replaces Jane at selector index one, using the original supplied Aasimar 28-bone GLB. The selected origin is intentionally placeholder only: no class, scores, background, starting gear or lore. Its Preview Sword Slash action plays a single loop-free copy of the user's original Right_Hand_Sword_Slash clip without altering that source animation. Only the Aasimar-specific preview camera yaw was adjusted to avoid occluding neighboring figures; no actor or bench was moved. Merchant house is west of the hub at (-29,0,-7), normalized from the original FBX to 6.6m maximum span with its original 2048px albedo, normal, metallic and roughness maps all preserved. Three dairy cows occupy a southwest pasture centered (-8,0,29), use the original 33-bone source model and three different original looping idle clips, and are enclosed by 38 existing-style repeatable fence segments with four collision walls. The original hay wagon is beside the enclosure at (-8,0,38.8). No farmer AI, crop mechanics, shop interaction or new gameplay controller was created. Godot mesh compression and automatic LODs are disabled; original image resolutions and lossless imports are preserved.

## 2026-12-06 â€” Merchant/farm Windows package [AASIMAR_MERCHANT_FARM_PACKAGED_LOCAL_2026_12_06]
VERIFIED LOCAL WINDOWS PACKAGE: G:\ChatGPT Projects\Forests of Hell\Hub Prototype\Restored Gameplay Test\Forests-of-Hell-Merchant-Farm-Test.pck (3191399686 bytes, SHA256 7cf3057edbb0f9b4d67733a7fda2e0fac9daade6a8e6540b5a97dc5251d86579). Matching runtime Forests-of-Hell-Merchant-Farm-Test.exe (96584192 bytes). Existing G:/ChatGPT Projects/Forests of Hell/Play Full Local Test.cmd now points to this package and retains prior isolated test saves. Godot source and packaged Gnome/Shifter menu -> character creation -> native original world hub -> saved reentry assertions PASS. Shifter packaged test process exit0, Gnome and separate asset integration packaged harnesses PASS their assertions but Godot exits with intermittent -1073741819 shutdown crash. Standalone graphical menu and native merchant/farm hub each launch and exit0. All original source assets/texture resolutions/bone maps/animations preserved; no public version bump, commit or push. Android and manual physical input testing remain outstanding.

## 2026-12-06 â€” Corrected Tiefling and Sea Elf character slots [CORRECTED_TIEFLING_SEA_ELF_SLOTS_LOCAL_2026_12_06]

UNRELEASED LOCAL SOURCE CHANGE: corrected 6-slot selector, keeping Aasimar and replacing John with Unknown Tiefling Paladin, Vaelith selector with Unknown Sea Elf (Male) Archer; original rigs/maps/animations/textures preserved. No standalone rebuild.

## 2026-12-06 - Corrected packaged roster and persistent loading UI [LOCAL_MENU_LOADING_AND_ROSTER_REPACKAGE_2026_12_06]

UNRELEASED LOCAL: correct previously stale Windows selector and add loading overlay for character selection
and hub. Fixed the local stale-executable issue: Play Full Local Test.cmd still launched a Merchant-Farm
package built before correcting John/Vaelith selector slots. The CURRENT source origin_character_select.gd
retains six slots in this order: Unknown Tiefling (Paladin placeholder), Unknown Assimar (Jane's prior
position unchanged), Unknown Sea Elf (Male) (Archer placeholder replacing selector Vaelith), Unknown Gnome,
Unknown Shifter, and previously existing Unknown Sea Elf. Vaelith remains a separate hub NPC. All source
28-bone GLBs and animation clips preserved; new placeholders remain deliberately not playable. Added an actual
persistent loading screen using existing ForestLoading autoload for New Character, Enter Hub, and
Gnome/Shifter Save&Play. A displayed overlay receives two render frames BEFORE heavy scene construction, then
resources load on a graphical driver using ResourceLoader.load_threaded_request with progress reported, using
safe synchronous path for Dummy/headless renderer. Overlay persists through destination setup, hides after the
selector or world scene reports ready, handles failures without abandoning menus. Consistent existing
black/gold minimal UI and serif HUD font. Original world controller/camera/HUD/action systems and character
saves remain unchanged.

## 2026-12-06 - Verified local packaged roster and loading [LOCAL_PACKAGED_ROSTER_LOADING_VERIFIED_2026_12_06]
LOCAL VERIFIED WINDOWS: packaged EXE Forests-of-Hell-Loading-Roster-Test.exe and PCK Forests-of-Hell-Loading-Roster-Test.pck (3215771248 bytes; SHA256 7e09fb140360c8ead5fba00abbd0559266454fa81ddf5227e755b9f7106d105b). Replaced old launcher target without deleting old packages; shortcut G:/ChatGPT Projects/Forests of Hell/Play Full Local Test.cmd now resolves to the matching new EXE/PCK. Real packaged main-menu and native hub graphical startup exit0. Packaged Gnome full gameplay/character persistence assertions PASS, but Godot headless harness crashed on shutdown (-1073741819); packaged Shifter complete flow PASS exit0. Packaged headless real UI menu->visible loading->corrected 6-slot selector->menu->visible hub loading->native world flow PASS exit0. Real packaged GLES3 GUI displayed both loading screens and all six correct portrait identities, reached original gameplay hub and printed LOADING_FLOW_PASS; graphics test harness crashed at teardown (-1, inherited resource cleanup). Source and packaged captures reviewed; loading screen matches minimalist black/gold UI. Stats for Tiefling Paladin and Male Sea Elf Archer remain placeholders; Aasimar in original Jane slot unchanged, Vaelith hub NPC retained. All original full-quality assets/rigs/maps unchanged. No public release or version increment, no commit/push. Manual Windows playthrough, Android and prior independent camera/blacksmith requests remain unverified.

## 2026-12-06 - Native source-height camera correction [ORIGINAL_CAMERA_SOURCE_HEIGHT_LOCAL_VERIFIED_2026_12_06]

UNPUBLISHED LOCAL BUILD: fixed predefined Gnome and Shifter original PC camera anchoring using original 28-bone source
head rather than global appearance human scale. Fixed the PREVIOUSLY UNIMPLEMENTED short-character camera bug in the
ORIGINAL world.gd gameplay camera; did not create a new hub camera or replace existing mouse look, zoom, stored
projection/settings or gameplay. The prior PC camera used a fixed 1.57m eye point multiplied by the global
appearance.cfg scale, even for predefined Gnome and Shifter source rigs that explicitly bypass appearance scaling. Now
predefined-avatar eye height is computed from the actual imported 28-bone source Skeleton3D mixamorig_Head bone's Y
position in the player reference frame. Camera source height = head bone Y+0.12m; first-person eye = source
height-0.10m, third-person aim/focus = 0.68*source height. The camera retains its unchanged perspective yaw, pitch,
distance, roll, input handling and action integration. The original customizable legacy character path stays unchanged,
including its current appearance-scaling behavior. No original bones, bone maps, animations, source meshes, textures,
model transforms, equipment mounts or collision geometry modified. Existing full native world hub/character
selector/loading screens preserved.

## 2026-12-06 - Approved combined local gameplay/UI [APPROVED_FULL_COMBINED_LOCAL_2026_12_06]

UNPUBLISHED combined source update: Implemented approved combined LOCAL Windows source changes: blacksmith
shelter max span 5m to 6m (scene scale 1.5), expanded 6.9x6.7m dirt foundation and resized back collider,
relocated smith back and aside to (29.95,0,-10.05) from (29.7,0,-9.7); user-supplied Minotaur original 28-bone
Heavy_Hammer_Swing length 1.833333s/56 tracks retained and full nonloop runtime duplicate plays all frames,
holds final pose 0.25s, restarts only at animation_finished. Gnome uses the existing source Shifter Idle_03
retargeted using supplied 28-bone maps/rest-aware project system; Shifter original Idle_03 plays via a
separate runtime looping clip. Other legacy source attacks use authored speed, not an artificial universal
0.5s, retaining 6-second action timing and 2x/3x cooldown reduction. All eligible level-one Wizard/Cleric
spells and cantrips automatically available by class/race/level, including Forest Gnome Minor Illusion. No
selected, learned or prepared spell lists restrict use; no mandatory selection. No material component or focus
requirements, with existing verbal/somatic restrictions retained. Character creator Cantrips/Spells screens
display full eligible spell artwork and information on click, with free navigation and full spellbook saved;
no selected-cantrip or selected-spell summary. Rest-time spell preparation UI disabled without deleting save
compatibility. Origin clearing and hub now share one original full-quality grass texture, UV density and
lighting. Original vector icons for universal gold Attack, Dodge, Dash, Disengage, Grapple, Shove, Knock
Prone, Hide, Search; colored special class/race actions, and original existing spell-icons reused across the
creator, Actions and PC HUD. Actions panel is vertically scrollable for all class-level eligible spells, with
43 named spell descriptions, full school/range/mana/counter information; not-yet-implemented spell effects
remain visibly disabled. Bludgeoning and other damage types use a small tooltip-labeled inline icon in Actions
details; normal weapon attack no longer displays 3D equipped item in Actions or PC primary HUD. Added
80-percent opaque black translucent gold-bordered background behind left origin steps, with original
font/layout/navigation preserved. No skeletons, source clips, bone maps, original models or textures altered.

## 2026-12-06 - Full local combined Windows package [LOCAL_COMBINED_PACKAGED_VERIFIED_2026_12_06]

LOCAL WINDOWS MATCHING PACKAGE VERIFIED. Shortcut G:/ChatGPT Projects/Forests of Hell/Play Full Local Test.cmd
points to Forests-of-Hell-Combined-Updates-Test.exe with matching Forests-of-Hell-Combined-Updates-Test.pck,
3215955347 bytes, SHA256 7c9f012a6ccc58c6ffc7bf4c474f5de0b9420fee85ca07d0cb44a53e231653eb. Legacy source and
public version unchanged. 9 original permanent documentation files updated. Godot4.5.1 full source complete
Gnome/Shifter creation+native hub+save/reload tests exit0; source approved combined
spell/class/catalog/icons/navigation/grass/smith test exit0; source hub smoke exit0. Real GPU four 1600x900 UI
images reviewed and saved. Full Windows export exit0. Packaged GUI normal menu and Gnome gameplay hub exit0;
packaged Shifter complete end-to-end exit0; packaged Gnome and combined assertions PASS before intermittent
Godot headless teardown access violation -1073741819. Displayed original world controls/camera/HUD intact.
Unverified exact hammer-head/anvil geometry throughout swing, real PC long-form animations at 1x/2x/3x,
Android device/touch, and unimplemented spell effects beyond the currently LIVE catalog. Existing source
rigs/maps/textures untouched, new icons original vectors. No commit, GitHub push, public version increment or
release.


## 2026-12-07 — Arcane portal and cartographer bounty board (LOCAL)

Imported the three user-supplied Meshy ZIPs. Source ZIPs are preserved byte-for-byte under assets-source/hub_portal_bounty_2026_12_07. SHA256: Portal OFF 1C16BC8D3A4C39C574BA45E7182653A6D6460CE98D46AE45B8ABA68FD4ED6C2C; Portal ON 539E6F4B3B8D42F0B5AE2FF23E3E203BF2163D840F5C602EA0E65867D3ECC0BD; Cartographer shrine AD8BE16A76D1B1DEBF60C87E4690273C36A2E5FB57A063C6147582DA5E8FB0.

Each source FBX is a static, unrigged mesh (no skeleton/animation was supplied or required). Portal OFF and ON geometry match: 4,912 vertices / 4,627 faces, approx 4.365m wide x 3.0m high x 2.736m deep after Y-up conversion. Bounty shrine: 3,671 vertices / 3,676 faces, approx 3.188m wide x 2.5m high x 1.020m deep. Four source PBR maps per asset are 2048x2048 (albedo, normal, metallic, roughness); maps were explicitly bound from the supplied ZIP extraction and embedded into each GLB. No resizing or lossy conversion. Blender 5.3 GLBs: godot/assets/hub_v1/portal_altar_off.glb, portal_altar_on.glb, bounty_board.glb. Godot scene import settings disable mesh compression and generated LODs; extracted PNG import uses lossless compress/mode=0.

Hub placement relative to Vaelith (4.2,0,1.5): portal center (8.5,0,1.5), cartographer bounty board center (1.1,0,3.45). Both appear in normal hub and scenery-only hub. Portal starts OFF; hub_v1.gd exposes set_portal_active(bool) to swap the two matching models without reloading. No player interaction, teleport destination, quest logic or board UI was specified or added; those remain future gameplay work. active_hub_models.json updated.

Godot 4.5.1 editor import/reimport completed exit 0. Windows Local resource pack export completed exit 0; PCK contains all three new GLB paths. A full EXE export was blocked because the Godot 4.5.1 Windows export templates are missing at the configured AppData template location, so the current Windows executable was copied unchanged from the latest Training Dummy Update package and paired with the newly exported PCK. New local package folder: Documents/ChatGPT/Android DnD Roguelike/Forests of Hell - Full Local PC Build/Portal and Bounty Update. The Play Forests of Hell.cmd launcher now targets that folder and continues to use the existing Playtest Profile. Previous build folders and saves preserved. Version remains 0.3.280 / build 301. No commit, push, tag or publication.

Validation limits: source/editor import and PCK resource inclusion passed. The attempted automated hub scene smoke did not produce its expected test marker; packaged headless startup exited with inherited ObjectDB/resource-leak warnings. No successful visual GPU capture, in-game portal-state toggle, collision/interaction test or manual PC playtest is claimed. The portal state setter is present but has no player-facing trigger. Verify placement/orientation and visual appearance in the local Windows launcher; install matching export templates before rebuilding the standalone EXE itself.


## 2026-12-07 — Local-only hub and character fitting follow-up

Added portal and bounty collision, increased portal height by 2m and rotated it 180 degrees using a parent transform, fixed Gnome 58-bone finger posing, added animation preview Play/Resume, hub-only 100 mana/s recovery, and visual-only Wizard cantrip effects. Godot 4.5.1 editor scan and focused portal, finger and VFX assertions pass. Mana assertions pass with inherited headless shutdown cleanup warnings. No public version or package change; no commit/push.

## 2026-12-07 — Portal and Grass Preview local package

Rebuilt the Windows Local PCK from the current Godot 4.5.1 source into a new isolated Portal and Grass Preview Update folder. Reused the compatible existing Windows host EXE unchanged because the Windows export template is not installed. The exported PCK mounts successfully in Godot and a packaged-resource test verifies the portal OFF/ON models, 180-degree rotation, 5m height, four portal collision bodies, bounty board collision, and grass tile resource.

The forest world now uses the existing simple 3D grass tile mesh (3,028 vertices; ~0.965m square source bounds) as the streamed ground chunk mesh on PC and Android Balanced/Quality. Android Performance, Super Performance and Ultra Performance keep the existing lightweight PlaneMesh. All six-biome world-space shader materials remain applied; this is a geometry preview, not a replacement of the biome texture system.

Tests: editor import/class scan completed; grass_tile_quality_smoke.gd PASS; portal_bounty_hub_smoke_cli.gd PASS; package_pck_verify_local.gd PASS after mounting the exported PCK. The headless dummy renderer reports resource cleanup warnings after the PASS marker, exit 0. GPU/manual appearance and mobile FPS testing remain pending. Previous packages and saves were preserved. No version bump, commit, push or release.


## 2026-12-07 — Local targeting, visuals, portal and fitting continuation

Implemented Q target cycling/hold unlock and red ground ring; Tab QT mouse aim/confirmation/cancel with camera restoration; spell impact identity/lifetime/cleanup; geometry-matched portal stair collision and dirt foundation; chunked 3D foliage with character clearances and phone density budgets; retained HUD icon textures plus synchronized digit/numpad assignments; and the original Minotaur/maul in Weapon Fitting. No source model, skeleton, clip or texture was changed. Existing dirty work preserved.

Headless import, targeting/action tests, full NVIDIA regression and full packaged menu/creator/hub/inventory/dummy/save/reload flow passed. The actual Testing Branch Room launcher now opens that scene directly and was checked with native Windows input. Full local launcher points to Local Continuation Update, keeping Playtest Profile and earlier builds. Version stays 0.3.280 / 301 and HEAD stays d20db71; no commit/push/publication.

Still open: legacy Sacred Flame test-avatar casting-clip prerequisite fails, inherited Godot exit resource warnings, physical Android/FPS testing and exhaustive manual spell/weapon-fit review. See [detailed implementation, controls, evidence and limitations](docs/local-continuation-2026-12-07.md). This is tested local source/package work, not release verification.


## 2026-12-07 — Single-layer grass tile and first world extraction
Replaced the separate ground/foliage renderer with an integrated single-surface grass/base tile, dense on PC and phone Performance/Balanced/Quality, flat on the two lower phone tiers. Tile shader prioritizes player visibility over foreground blades without modifying rigs or bypassing walls. Removed retired foliage scripts. Extracted targeting and ground rendering from world.gd (5,038 -> 4,825 lines). Current engine/GPU, tile coverage, biome/scenery and packaged menu/creator/hub/save/reload tests passed. Physical Android, extreme-camera acceptance and pre-existing exit warnings/missing test-avatar casting clip remain open. No publication/version change. See [verification](docs/single-grass-tile-world-extraction.md) and [next focused refactor handoff](docs/world-refactor-handoff.md). User requests subsequent passes focus on reducing world.gd.


## 2026-12-07 — World refactor pass 2
Extracted spell impact/preview rendering and persistent fog/Faerie Fire visual ownership into world_spell_visuals.gd. world.gd: 4,825 -> 4708 lines. Gameplay resolution/costs unchanged; nine extracted bodies verified equivalent after context qualification. Focused headless/GPU visual tests and full graphics integration passed, as did packaged menu/creator/hub/inventory/dummy/save/reload. Existing casting-clip and shutdown-warning limitations remain; physical Android unverified. No publication/version change. See [pass 2 evidence](docs/world-refactor-pass-2.md) and [next focused handoff](docs/world-refactor-handoff.md).


## 2026-12-07 — World refactor pass 3
Extracted movement/locomotion/collision/portal stepping into world_player_motion.gd and camera framing/input/preferences/first-person restoration into world_player_camera.gd. Tick order preserved; eleven helper/block comparisons match previous behavior. world.gd 4,708 -> 4503 lines. Focused and full integration passed headless/GPU; source camera-height checks passed for Gnome58/Shifter28. Existing casting-clip/shutdown-warning limits and physical Android acceptance remain open. Local package World Refactor Pass 3, no GitHub/version change. See [pass 3 evidence](docs/world-refactor-pass-3.md) and [handoff](docs/world-refactor-handoff.md).


## 2026-12-07 — World refactor pass 4
Extracted scenery plans/cache/chunk residency/queues/loading/visibility into world_scenery_stream.gd; world.gd 4,503 -> 4357 lines. Preserved RNG/placements/transforms/budgets; seven extracted bodies match. Actual forest streaming passed headless/GPU, including unload/reload and mobile limits; desktop startup, import and packaged gameplay/save/reload passed. Existing shutdown/casting-clip limits remain, physical Android unverified. Local package World Refactor Pass 4, no GitHub/version changes. See [evidence](docs/world-refactor-pass-4.md) and [handoff](docs/world-refactor-handoff.md).


## 2026-12-07 — World refactor pass 5
Extracted clock/time/wait/persistence and lighting/cover/source lifecycle into world_clock_lighting.gd; world.gd 4,357 -> 4268 lines. Fifteen extracted bodies/blocks match prior source; rule helpers and saves unchanged. Focused headless/GPU time/lighting checks, continuation integration, import and packaged gameplay/save/reload passed. Existing shutdown/casting-clip limits remain; physical Android unverified. Local package World Refactor Pass 5, no GitHub/version change. See [evidence](docs/world-refactor-pass-5.md) and [handoff](docs/world-refactor-handoff.md).


## 2026-12-07 — World refactor pass 6
Extracted rest state/UI/lifecycle, supplies, hit dice, Arcane Recovery and resource persistence/spending into world_rest_recovery.gd; world.gd 4,268 -> 4148 lines. Fifteen bodies match prior source, rules/saves unchanged. Focused headless/GPU rest checks, continuation integration, import and packaged gameplay/save/reload passed. Existing shutdown/casting-clip limitations remain; physical Android unverified. Local package World Refactor Pass 6, no GitHub/version change. See [evidence](docs/world-refactor-pass-6.md) and [handoff](docs/world-refactor-handoff.md).


## 2026-12-07 — World refactor pass 7
Extracted inventory/equipment/loot integration, cached stats and character-sheet assembly into world_inventory_equipment.gd; world.gd 4,148 -> 3894 lines. Eleven methods match prior source; stats/visuals/saves unchanged. Focused headless/GPU checks, action integration, import and packaged Shifter/Gnome gameplay/inventory/save/reload passed. Existing shutdown/casting-clip limits remain; physical Android unverified. Local package World Refactor Pass 7, no GitHub/version change. See [evidence](docs/world-refactor-pass-7.md) and [handoff](docs/world-refactor-handoff.md).


## 2026-12-07 — World refactor pass 8
General/racial ability handling extracted into world_abilities_controller.gd; world.gd 3,894 -> 3631 lines. Fifteen bodies equivalent; resources/costs/saves unchanged. Focused headless/GPU, continuation and packaged full-game Shifter checks passed. Physical Android unverified; inherited shutdown/casting clip limits remain. Local package World Refactor Pass 8; no publication/version change. See docs/world-refactor-pass-8.md and docs/world-refactor-handoff.md.


## 2026-12-07 - Autonomous world refactor completed (passes 9-17)
Extracted origin actions, spellbook, spell targeting/effects, player status/combat/presentation/controls and scene construction one at a time. world.gd 3,631 -> 1,403 lines (original 5,038); 155 bodies equivalent. Each checkpoint verified, then final GPU/headless regression suite and full packaged Shifter/Gnome creator/hub/inventory/dummy-attacks/save/reload passed. Full local launcher now selects World Refactor Pass 17; existing profile retained. No publication/version change. Physical Android unverified; inherited shutdown/casting-clip limits remain. Refactor phase complete; no next automatic extraction pending. See docs/world-refactor-completion.md and docs/world-refactor-handoff.md.


## 2026-12-07 - Local goblin bounty baseline
Implemented E board -> creator-styled kill-three bounty -> ON portal -> E entry -> three separated randomized native goblins -> three-second completion return -> hub portal landing/OFF. Accepted/partial progress and normal HP/resources persist. Both supplied GLBs byte-identical; all 28 joints/skin mappings, three source clips/56 tracks each, and all original 2048px texture channels verified in standalone GPU asset checks. Full quest normal-attack flow, regression checks and Gnome full-game save/reload passed. Local Goblin Bounty Baseline build only; no GitHub/version change. Future unlock triggers/rewards undefined; physical Android unverified. See docs/goblin-bounty-baseline.md.


## 2026-12-07 - Cursor Q targeting and C unhide
Q selects near the cursor/center aim, cycles only overlapping pointed enemies, and preserves a lock over empty space. Invalid PC targets clear without unrelated automatic replacement; hold-Q unlock and touch Lock preserved. C now exits hiding and automatic crouch, restores normal walking speed and saves state without extra action cost; Shift+C stays independent. Focused headless/NVIDIA/standalone checks, continuation and goblin bounty regressions passed. Full local launcher selects Cursor Targeting Baseline. No publication/version/asset change; physical Android unverified. See docs/cursor-targeting-hide-toggle.md.


## v0.3.281 — approved baseline publication (in progress)
User approved pushing the complete local baseline. Version 0.3.281/build302 prepared with native goblin bounty, cursor Q/C unhide, current creator/inventory/grips/hub, single-surface grass and world modules. Portable current checks, exact source/import provenance, active content scope and single Godot publisher prepared. Local checks passed; hosted build, signed artifacts, updater manifests and release verification pending. See docs/release-v0.3.281.md.


## 2026-12-07 - v0.3.281 published and verified

User-approved baseline published to main and stable v0.3.281 (code 302), release source e617214324fd5766db78c55164f78e4ebacf321e. Clean CI source suite and compact installed-game hub/bounty/combat/timed-return gate passed; production Android identity verified. Actual hosted APK/Windows ZIP hashes match updater manifests and GitHub digests; ZIP integrity passed. Both platform manifests reference two verified active content packs. Release: https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/tag/v0.3.281 . Build run: 47892163001. Full evidence and installer hashes: docs/release-v0.3.281.md. Two release-gate fixture repairs required; original assets unchanged. Physical Android/manual visual acceptance remains untested; inherited shutdown warnings remain. Private local saves/backups and unrelated untracked work retained.

## v0.3.287 — 2026-12-08 — Prevent redundant Android character-pack downloads

- Add a fail-closed, cross-host source-equivalence check before reusing the original v0.3.282 Android character pack. An unchanged committed asset/import tree and Godot engine version are required; source or import changes still force rebuilds.
- Add automated negative regression tests for changed source models and changed Godot engine pins. Wire them into Stormfather's signed local release pipeline.
- Keep v0.3.286 character/equipment UI changes while restoring the previously cached character pack reference. See `docs/asset-pack-cross-host-reuse-v287.md`; device-side update behavior remains to be confirmed.
`n## v0.3.288 � 2026-12-08 � Mobile first person and Vae cutscene polish`n`n- Vae faces the player in the opening cutscene and uses the retargeted Idle_10 clip in story and hub appearances.`n- New Character starts Day 1 at 8 AM, resets narrative/quest flags, and replays the intro while retaining character, Essence, inventory and downloaded packs.`n- Mobile first-person/third-person toggle, touch-look and saved camera mode; camera and filtered body meshes refresh after switching characters.`n- Regression: new first-person/story smoke, responsive mobile HUD, existing story/quest and party tests. Physical phone and visual QA pending. See docs/mobile-first-person-vae-v288.md.`n

## v0.3.289 — 2026-12-08 — Vae cutscene facing correction

- Fixed Vae's opening cutscene profile: her actual GLB faces local +X, so its portrait root is rotated -90° to face the camera, retaining the original skeleton and `Idle_10` animation.
- Verified front-facing appearance using Godot GPU-rendered frames at 0.2, 1.0 and 2.0 seconds. Strengthened the mobile story regression to check the true source-forward vector against the camera, not just a zero rotation. See `docs/vae-cinematic-facing-v289.md`.

## v0.3.290 — 2026-12-08 — Per-device draw distance and mobile hub preload

- Settings > Performance now offers a saved 20–100 m Draw Distance slider on Android and PC. First-run defaults adapt to mobile Ultra/Super/Performance/Balanced/Quality at 20/25/40/50/65 m; PC defaults to 90 m. Saved manual choices override preset suggestions.
- Gameplay camera clipping, bounded forest scenery chunks and mobile heavy hub groups respect the distance. Camera-facing group prioritization, preloading beyond visible radius, unloading hysteresis and strict heavy-group residency limits mitigate pop-in while protecting memory.
- Added mobile/PC settings and streaming tests and updated affected scenery/phone-quality regressions. No source GLB, skeleton or texture changes. See docs/mobile-draw-distance-v290.md.
- Fixed the persistent release coordinator's overly broad duplicate-builder detection, which mistakenly counted its own `--file scripts/local_release.py` argument as an active build. Added a command-line regression test so future pipeline edits can publish in one operation.

## v0.3.291 — 2026-12-08 — Remove LOS-based enemy hiding; audit hub memory

- Enemy body and mobile visual meshes no longer disappear due to line-of-sight, darkness, stealth or mobile distant animation sleep. Combat targeting/cover rules and reduced distant animation CPU use remain unchanged.
- Mobile hub heavy scenery is selected by proximity instead of camera facing, while retaining RAM-based group caps and distance streaming. Added Android enemy-visibility and camera-turn regression gates.
- Asset/memory audit identifies farm cows, large cow textures, hay wagon and maul as high-cost sources; verified previous phone low-memory kill and headless memory measurements. No source asset quality was reduced. Details: docs/enemy-visibility-and-memory-v291.md.

- Same-release follow-up: **Removed the entire hub farm** (three cows, hay wagon, pasture fencing/colliders, pasture dirt path and farm streaming). Merchant, blacksmith, Vae, portal and perimeter fence remain. Tests confirm former farm coordinates contain no farm models; original cow/wagon source assets remain archived and are no longer loaded, preserving cached content packs.

## v0.3.292 — 2026-12-08 — Eclipsed Wilds procedural graphics world and 3D grass toggle

- New **2,048 × 2,048 m** procedural Eclipsed Wilds exploration realm accessible from a destination selector on the existing hub portal, independent of the bounty. Retains the original bounty portal choice and quest state. Return from its own portal or Return to Hub control.
- Original Godot-generated terrain with real walkable collision, rolling ridges, shader-textured multi-biome ground, seeded pine/silverleaf groves, instanced rocks/crystals/grass, animated river, sky, illuminated arcane ruins and architecture. Desktop prioritizes fine terrain geometry, shadows, visibility and scenic density; Android uses chunked/tiered scenery while preserving the existing character visuals.
- **Enable 3D Grass** is now a saved device-local on/off toggle in Settings → Performance. Initial defaults remain on at mobile Performance/Balanced/Quality and off at Ultra/Super, but a manual choice overrides every preset. The underlying grass texture remains available in all modes.
- Added Tour Landmarks for convenient visual benchmarking and tests for portal roundtrip, Android bounded streaming, grass preference persistence, desktop-generated scenery and original bounty-state preservation. No existing character rigs or user-supplied source textures were changed. See docs/procedural-world-v292.md.

## v0.3.293 — 2026-12-09 — Eclipsed Wilds PC-quality graphics on Android

- **Deliberate full-fidelity Android graphics showcase:** procedural world now uses the same detailed branched tree meshes, foliage materials, terrain tessellation, 620m camera far plane, shadows, clouds, and vegetation density as Windows. Android keeps only a 7×7 detailed-chunk residency bound rather than the 9×9 PC bound; existing saved 3D grass toggle remains functional.
- Replaced simple tree cones and spheres with five richly branched tree variants, separate shaded bark/leaf materials, large GPU-instanced 3D grass, ferns, bright meadow flowers, jagged basalt, detailed soil/leaf-litter shaders, and moving river foam. Added a procedurally generated cloud cover and mountain ranges up to 140m, plus a continuous low-cost distant relief terrain beneath high-resolution walkable chunks.
- Expanded existing magical ruins with intricate masonry and inlays, and added three distant sites to the tour: Stormglass Watchtower, Ancient Highland Citadel, Veiled Silver Falls.
- Added an Android full-fidelity regression; updated mobile streaming tests for the larger 49-chunk detail budget. Physical Android FPS/RAM/thermal testing remains intentionally pending; this is an ambitious graphics experiment, not a promise the phone can sustain it. See docs/eclipsed-wilds-pc-quality-v293.md.

## v0.3.294 — 2026-12-09 — Major Eclipsed Wilds tree geometry reduction

- Simplified ONLY original generated pine and broadleaf tree branching/leaf meshes in `procedural_expedition_foliage.gd`: pine/silver pine canopy vertices 38,220 → 7,200 (**81% less**); broadleaf/autumn/ashen 9,720 → 2,016 (**79% less**). Real tapered trunks, radial boughs, side twigs, leaf-shaped triangles, colors and both material surfaces remain—not cone placeholders.
- Tree count, randomized tree placement, 3D grass toggle/density, rocks, flowers, terrain detail, water, sky, 620 m viewing range, lighting/shadows, portal/bounty logic, character assets and chunk budgets remain unchanged.
- Updated mobile visual regression to assert the new mesh bounds and added a direct five-tree geometry regression to signed release tests. Hardware FPS improvements are a hypothesis until measured.

## v0.3.295 — 2026-12-09 — Eclipsed Wilds shadow load and landing preload

- Reduced ONLY generated expedition shadow expense: directional sunlight now uses a single orthogonal shadow region with 42m shadow range and softer/shorter shadow filtering; procedurally instanced trees, flowers and crystals no longer cast real shadow maps, while low-cost close stone/terrain shadows remain. Existing world/hub lighting, actual procedural tree meshes, vegetation density, ground/water, 3D grass preference and camera draw distance were retained.
- Eclipsed Wilds waits behind the existing loading overlay while building all nine 64m landing sectors (3×3 neighborhood) including terrain collision and scenery, then warms three process frames before enabling player gameplay and hiding the overlay. Distant world generation continues to stream normally after entry; no global new loading pass.
- Added verified spawn/shadow regression checking game remains inactive until the 3×3 landing area/colliders are ready, forest shadow-caster removal, retained rock shadow casters and continued streaming. Android grass-toggle and hub portal roundtrip tests remain green. Actual physical device FPS/loading performance remains to be checked.

## v0.3.296 — 2026-12-09 — Live terrain distance and FPS display

- Added independent Eclipsed Wilds **Terrain Loading Distance** setting with persistent 9, 25 or 49 detailed terrain chunks, default 49 on Android; this does not alter camera draw distance, original 2km mountain relief, grass geometry or character appearance. An in-game pause change immediately queues and unloads detailed terrain without restarting the scene. The default PC detail radius remains unchanged until explicitly adjusted.
- Added a persistent **Show FPS Counter** on/off preference, off initially, visible live in Eclipsed Wilds; updates about once per second and works independently of chunk loading.
- Both controls are available under Main Menu → Settings → Performance, Android in-world Pause, and desktop Pause → Settings. Existing audio, combat, hub return, grass switch and original release options remain.
- Added isolated PC and simulated Android end-to-end tests for main menu defaults, persistence, pause controls, live 9→49 streaming, real-time FPS visibility and restoration of preferences; other world/grass/spawn tests continue to pass.

## v0.3.297 — 2026-12-09 — Camera-aware Eclipsed Wilds scenery culling

- New **camera-direction scenery culling** in the generated Eclipsed Wilds realm, preserving first- and third-person modes. Trees, rocks and crystals are now GPU-instanced in four 32m spatial groups per species rather than single 64m sector-wide groups, so scenery behind/outside perspective camera view can be skipped without unloading or regenerating it. Dense grass/fern/flower groups stay in 64m groups to control draw-call count.
- Conservative 0.12s visibility update, near-camera and field-of-view margins, independent rendering ranges (trees 175m; rocks 125m; grass and other small plants 60m). Distant mountain terrain, physics collision, 9/25/49 detailed terrain sectors, shadows, character animations, source meshes, player controls and original hub/quests unchanged.
- Added PC, simulated-mobile and 9-chunk/grass-off camera-turn tests confirming culling actually toggles batches, restores them on turning back, and does not regenerate terrain. Real Android FPS difference remains unverified until phone testing. See docs/eclipsed-wilds-camera-culling-v297.md.

## Unreleased candidate — 2026-12-09 — Bring Lite performance experiment to main

- Main-compatible working source integrates 157 lighter GLBs and optional hub/expedition 15-second FPS and performance diagnostic toggles. Preserves main Android package ID, original production signing, current gameplay and latest Duskbound assets. **Not yet released**; Godot import, provenance, Android/Windows packaging and device FPS validation pending. Details: `docs/main-lite-performance-integration-2026-12-09.md`.
