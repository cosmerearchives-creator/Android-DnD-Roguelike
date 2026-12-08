# Forests of Hell v0.3.282 — six-character equipment and hub continuation

Status: source candidate; published release pending CI confirmation.

## Approved scope
- Paladin maul replaced by supplied Voidreaver Greatsword, ordinary 2014 5e greatsword rules (2d6 slashing, heavy/two-handed).
- Azuremoon Bow for Sea Elf Rogue (ordinary shortbow), Sunforged Scepter for Tiefling Cleric (ordinary mace), Aegis Shield (ordinary shield, +2 AC), Azure Starforged Cannon for female Sea Elf Artificer (temporary ordinary light-crossbow rules, no unapproved firearm mechanics).
- Five original ZIP archives preserve FBX and all four unmodified PBR source maps. Derived Godot GLB props and full-quality texture channels; no lossy resampling or compression.
- Original player skeletons preserved. Signature props attached to appropriate supplied 28-bone rigs. Female Sea Elf cannon attack uses tested 56-track retarget of a supplied male Sea Elf hand-crossbow clip.
- Six-character shared inventory, Essence economy, transfer/ownership, hub switching and streaming companions, minotaur blacksmith Attack idle, bounty Essence conversion, target range yellow highlight and Android hub memory mitigation.

## Local validation
- Godot 4.5.1 source asset import completed. Five GLB prop meshes and maps audited.
- Final character equipment and Artificer cannon animation smoke tests passed.
- Shared inventory transfer, hub party switching, normal rules and module tests passed.
- Baseline menu-to-creator-to-hub Gnome and Shifter tests passed with shared Essence expectations.
- Local Windows and Android PCK exports contain all five new GLBs.
- Hands/prop appearances on physical devices and physical Android memory behavior remain unverified. No invented asset or rig has been added.

## Publication
- Version v0.3.282, Android version code 303, unchanged package identifier/signing identity.
- Reuse unchanged environment pack from v0.3.281; update only characters content pack.
- Publish only once Actions produces signed Android APK, Windows x64 ZIP, and verified update manifests.
- Retain older v0.3.281 release and all unrelated local saves, backup and experiment files.
