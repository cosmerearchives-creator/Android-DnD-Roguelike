# Expanded shared spellcasting on the level-one runtime

This is the second Batch 1 increment. The existing Wizard and War Cleric use the shared paths. The original source models, skeletons, bone maps, textures and animations keep their verified pack identities.

- Casting checks verbal speech, somatic hands and equipped class-appropriate material providers. A Wizard can hold an arcane focus. A Cleric can wear a holy symbol or mount a symbol on a shield. A component pouch is equipped at the waist. Ordinary spell materials are abstracted by a focus or pouch. Chromatic Orb requires the actual diamond and Protection from Evil and Good still consumes holy water. A held valid focus can serve the somatic hand only for a spell that also uses the focus as its material provider.
- The spellbook shows available spells and unprepared book or class entries. Four saved cast slots only accept available spells. The list preserves greyed assignments when a slot is depleted or a spell is unprepared. Windows shortcuts can be reassigned to the number keys. Android uses the expandable spellbook panel. Shield opens reaction settings.
- Self and individual targeting retain existing rules. The area controls now preview eligible ground points and aim Burning Hands or Thunderwave with an existing target lock and manual adjustment. Hostiles in relevant previews are marked, and Sleep and Grease visibly warn when the caster is in the area. Preview cancellation spends no resource.
- Reaction settings allow enabling, disabling and ordering the current Shield and Opportunity Attack entries. Shared selection uses ordered eligible entries. The current resolutions expose one eligible reaction each and spend the existing shared reaction resource.
- Slot modes support lowest, highest and explicit choice when multiple slots are available. The runtime keeps pact resource IDs separate. Scaling covers damage dice, healing dice, Magic Missile darts, Bane and Command targets, Sleep HP, Fog Cloud radius, False Life temporary HP and water area size on the current catalog. No higher spell slots are granted to level-one characters.
- Shared extended-cast handling reserves an action per cycle, runs on gameplay time, and ends without spending a slot when interrupted. Out-of-combat confirmation uses time advancement and an existing authored cast animation. The tested level-one catalog has no live extended non-ritual spell to validate end to end. The test exercises cancellation using an injected cast duration.
- The previous release provides preparation timing, ritual confirmation and persisted Grease/Fog Cloud behavior. Allied targeting, ally-aware automatic AoE, multi-target buffs that require allies, class-specific future focus gear and tests of higher-level gameplay retain their documented dependencies. Current forest weapon magic is still the primary target for Detect Magic. No later batch started.

Rules reference: [2014 Basic Rules, Spellcasting](https://www.dndbeyond.com/sources/dnd/basic-rules-2014/spellcasting).


## v0.3.275 hostile roster update

The forest and Mobile Combat Test Arena no longer request or spawn the original male hostile body. The remaining female humanoid still supplies the same encounter counts, race variation, gear and respawns. The original 82-joint male GLB remains available to the fitting room. Its weapon-clip compatibility reference loads only when an 82-joint rig is actually checked. Desktop hostile and legacy-rig tests plus simulated mobile arena and forest startup passed.
