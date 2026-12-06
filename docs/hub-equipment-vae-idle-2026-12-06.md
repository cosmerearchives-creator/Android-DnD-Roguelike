# Blacksmith hub: scaling, Vaelith idle and predefined starting equipment

## Implemented

LOCAL IMPLEMENTED/TESTED (Windows source; no GitHub push): blacksmith workshop original 4.000m max span uniformly enlarged to 5.000m (scale 1.25), blacksmith house original 4.600m max span uniformly enlarged to 6.600m (scale 6.6/4.6); associated static colliders and shop dirt pad adjusted. Neither raw FBX/ZIP/GLB nor textures modified. Vaelith (original user-supplied 28-bone GLB, human form) uses an EXISTING Shifter-source Idle_03 animation, retargeted through the existing origin_idle_retarget.gd 28-bone name/hierarchy/rest-aware mapping. The original Vaelith Walking/Running/Skating and source Shifter Idle_03/Idle_10/Idle_4 clips remain untouched. No new animation or new skeleton. Removed wrongly attached Mindcrystal Staff from Vaelith; the user-supplied original staff is now the predefined Gnome Wizard's one physical starting item, equipped in Main Hand and instanced at the Gnome original mixamorig_RightHand source bone. Staff item ID mindcrystal_staff uses standard 2014 quarterstaff mechanics (1d6 bludgeoning, versatile 1d8, 4 lb, no added magical effects); original mesh/UV/PBR textures remain unchanged. To maintain upright mesh orientation, original 2499 staff vertices were inspected; source shaft principal axis was measured 29.3 degrees from model Y. The source-bone rest orientation and original model diagonal are corrected via child-node transform only. Existing local Gnome saves get one nonduplicating staff grant with a persistent marker. New Gnome saves start with exactly one Mindcrystal Staff + 5 GP; Shifter Longtooth Monk remains unarmed, no armor/shield, cosmetic garments only, 5 GP. The class/tool proficiencies do NOT create physical tool items automatically. Both existing PC minimal_inventory_screen.gd and phone inventory_screen.gd use the saved original Gnome or Shifter source GLB (28-bone rigs, all original clips/maps/skins preserved), not the old white human mannequin. The equipped Gnome staff is visible on player model and inventory portrait, and inventory item icons now render its original 3D asset instead of a missing-model symbol. Existing world.gd camera, HUD, player interactions, actions, combat and UI architecture remain unchanged.

## Verification

Tests: Godot4.5.1 editor import/parse exit0; full_restored_gameplay_character_flow_local.gd Gnome and Shifter each PASS with engine exit0 and asserted new scale/idle/staff/character-specific inventory portrait + native world HUD, camera, real save/reload; gnome_staff_orientation_audit.gd PASS 2499 source vertices and upright original-shaft vector y=0.999989; updated hub_v1_smoke PASS 400x400 world/fence/minotaur plus new building scales and retargeted Vaelith; unknown_shifter_rules_local and unknown_shifter_runtime_local PASS; graphical PC OpenGL screenshots updated for Gnome and Shifter inventory show the correct original characters and item preview, 1600x900 saved with exit0. Inherited Godot dummy/GL shutdown RID leakage warnings persist. Full physical keyboard and Android test are still unverified.

## Physical starting inventory (local origin builds)

- Unknown Gnome — user-supplied Mindcrystal Staff (equipped Main Hand; ordinary quarterstaff 1d6 bludgeoning or versatile 1d8), 5 GP. Existing cosmetic Gnome clothes on source character GLB; three Wizard cantrips and six level-one spells are saved in character profile. No other physical starter item is currently granted.
- Unknown Shifter — no weapon/darts/armor/shield, source model's cosmetic Monk clothing only, 5 GP. Tools Woodcarver's Tools and Herbalism Kit are proficiencies, not physical inventory items. No mana.

## Potential models for user to provide

Optional physical spellbook, woodcarver's tools, herbalism kit, bedroll/pack/other carried gear if physically represented later, and future shifted Shifter model. No new characters or skeletons invented.

## Status

Local-only source + automated+graphical QA, public version unchanged, no commit/push/release. Full manual Windows and Android hardware still open.
