# Combined level-one spellcasting candidate

Local working-tree checkpoint based on public v0.3.264. The user authorized one combined release for shared spellcasting, Wizard and War Cleric. The user separately approved deferring Spare the Dying until downed allies exist.

## Connected locally

- Wizard spellbook choices and explicit Wizard/War Cleric preparation limits based on the character's final casting ability. War Cleric domain spells appear separately.
- Character-scoped first-level spell slots and War Priest charges, long-rest recovery, a long-rest preparation menu, and daily short-rest Arcane Recovery for a spent Wizard slot.
- Shared spell menu, action and bonus-action gating, basic verbal/somatic/material and armor checks, ability-based attack and DC, targeting, slot consumption, and concentration/lasting-effect state.
- Live effect paths for Fire Bolt, Poison Spray, Sacred Flame, Inflict Wounds, Cure Wounds, Healing Word, Blade Ward, Mage Armor, False Life, Shield of Faith, Divine Favor, Longstrider, Guiding Bolt, Ray of Frost, and Ray of Sickness.
- War Priest grants a limited bonus-action weapon attack after a regular Attack action.

## Verification and outstanding work

Godot 4.5.1 on Windows, six isolated runs passed after the final source repair. The candidate test ran in desktop and simulated Android modes, exercising spell slots, recovery persistence, bonus spell restrictions, concentration, Guiding Bolt, and War Priest. Fighter, class creator, combat, and rest regressions also passed. This is not a per-spell or physical Android verification.

Pending: the other approved spells, including multi-target selection, area and environmental effects, Shield's reaction timing, rituals, and their effects and acceptance tests. Verify the complete creature preparation and recovery loop, Windows/Android release builds, updater manifests, and physical responsiveness before calling the combined release complete. Version and production workflow were not changed for this checkpoint.

## Area, reaction, and multi-target continuation

Connected Burning Hands and Thunderwave with caster-relative cone and cube checks, cover filtering, one shared damage roll, half damage on successful saves, and Thunderwave push on failed saves. Shield is an opt-in automatic reaction that spends a slot when its AC bonus prevents a hit. Magic Missile lets the player assign three darts across visible targets in range, resolving their damage without an attack roll.

The expanded casting candidate passed on Windows and simulated Android. The existing combat and Fighter tests also passed after the area and Shield changes. Ground-point spells, rituals and the rest of the approved roster are still in development. No signed package or release was produced.

## Ground spells and Detect Magic continuation

Sleep, Grease and Fog Cloud now use a world-space point picked with a click or tap. Range and solid cover are checked before spending a slot. Sleep spends its rolled HP budget on eligible creatures from lowest current HP upward and ends on damage, expiry or the Wake Sleeper action. Grease applies difficult terrain and Dexterity saves on entry and at six-second intervals. Fog Cloud obscures sight while concentration lasts.

Detect Magic uses a slot or an uninterrupted ten-minute ritual in a safe area. The current aura resolver detects existing enhanced enemy and corpse weapons. Solid world collision is used as a conservative proxy for blocking barriers because the world has no barrier thickness/material metadata. No wind or other environmental dispersal support is present for Fog Cloud.

Six isolated checks passed after these changes, covering casting (Windows and simulated Android), Fighter, creator, combat and rest. Rendered ground-picking and physical Android touch remain unverified. The combined release is still uncommitted and unpublished while the approved spell roster is incomplete.

## Combat, utility and movement spells continuation

Connected Acid Splash, Bless, Expeditious Retreat, Guidance, Jump, Light, Resistance, Sanctuary, Shocking Grasp and True Strike. Acid Splash supports a single creature or an optional second creature within 5 feet of the first. Bless applies to the player in the current solo world. Guidance and Resistance automatically spend their die on the next supported check or save. Light uses the equipped main-hand object, and Jump adapts the existing real-time trajectory. True Strike uses the next six-second combat window and is cleared on world reload because roaming targets are transient.

The final casting smoke passed on Windows and simulated Android. Existing Fighter, world combat and rest checks also passed. The registry has 33 of 42 unique catalog entries connected. Eight effects remain in scope: Bane, Chill Touch, Chromatic Orb, Command, Create or Destroy Water, Protection from Evil and Good, Thaumaturgy, and Witch Bolt. Spare the Dying remains deferred. No version bump, commit, push or publication.
