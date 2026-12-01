# Forests of Hell v0.3.245 — Master Race Sheet, Head Models & Death Animation

Authoritative sheet: https://docs.google.com/spreadsheets/d/1nFqm2qt6Qu8iTXvQCbHiSIaYe58EG6O_8LIOtZY9Wb0/edit?gid=0

## Player and hostile-NPC race head policy

`race_head_rules.gd` resolves every sheet row to a head family, chosen from the matching male/female source GLB. Both the creator and hostile NPC spawner use the shared race catalog; player head choices and per-race fur colors persist. Hair styles and saved hair configuration are untouched.

- Half-Elf: Human or Elf.
- Orc, Half-Orc, Bugbear, Firbolg: Orc.
- Shifter: Lupine, Ursine or Feline, with family-specific fur colors.
- High Elf, Wood Elf, Drow, Eladrin, Shadar-kai: Elf.
- **Sea Elf: its dedicated Sea Elf head**, per the updated sheet and explicit user confirmation.
- Tiefling, Human, Halfling, Aasimar: Human.
- Githyanki and Githzerai: Gith.
- Goblin and Hobgoblin: Goblin.
- Gnome: Gnome; Dwarf and Goliath: Dwarf.

Blank `Fur` cells forbid fur. Bugbear, Firbolg and Shifter automatically get fur, choosing only from the sheet's respective three-color sets. Shifter palettes follow the selected Lupine/Ursine/Feline family. Head choices in the creator are limited to the listed family options; multi-family races expose the valid options. Fur enablement/color are not freely editable when race-controlled.

The 24 complete source head combinations represent 12 male/female families. Twenty-three new GLBs are copied into `godot/assets/appearance/heads/races/`. The already-integrated female Goblin at `female_goblin_head_only.glb` is reused, not overwritten. Source GLBs have no skin joints: each is rigidly attached to the original `mixamorig_Head` bone. Both the existing female 66-bone and male 82-bone rigs are retained unchanged, and duplicate modular ear meshes are suppressed for these complete heads. Male non-race body skull triangles are hidden with a temporary runtime mesh derived from identical source vertices and weights. No original body GLB is modified.

**Optimization:** User-supplied Female Gith Head.glb contains **1,242,510 triangles (29.8 MB)** unlike the approximately 3K-triangle other new heads. Blender-derived `female_gith.glb` has 3,000 triangles (55 KB), keeping the original source unmodified. No source head texture is compressed. The dedicated Firbolg head assets are retained in the family library, but the current authoritative sheet calls for the Orcish head on Firbolgs.

## Death animation

`death animation.glb` contains one `falling_down` clip: 66 Mixamo-style bones and 192 animation channels, plus an attached character mesh. The derived animation source `godot/assets/animations/death_falling_down_source.glb` preserves the skin, joint maps and all clip buffer data while replacing the attached 3D model with a tiny triangle marker, removing all associated image/material data. This reduces the runtime asset from 11.45 MB to approximately 268 KB.

`humanoid_death_animation.gd` retargets that clip through the previously validated full joint map to either a 66- or 82-bone humanoid skeleton, not a substitute rig. When the player or a hostile adventurer dies, locomotion and attack animations stop and the falling clip plays once; the corpse retains its search/loot functionality. Other non-humanoid creature death behavior remains unchanged.

## Verification and release pipeline

- `scripts/verify_race_heads_v245.py`: all 23 added heads, approximate 3K-triangle budgets, retained female Goblin and complete 66/192 animation-only source.
- `tests/race_heads_death_v245_smoke.gd`: 52 valid race-head-gender combinations, both death rigs, no second ear pair, fur family/color restrictions.
- `tests/hostile_races_v217_smoke.gd`: eight melee raiders with supported male/female skeletons and original weapon animation overlay.
- Relevant legacy fur shell, head attachment and skin palette tests pass in a clean `FOH_TEST_PC=1` environment.
- `tests/android_mobile_performance_v236_smoke.gd`: **fixed the v0.3.244 GitHub Actions failure**. The old test incorrectly required 1,666 selected/rendered vegetation objects under phone Performance/ Balanced density settings. The corrected check verifies the 1,666 original deterministic authored placements and 40 original variants, while allowing reduced resident instances according to quality settings. Simulated Performance start validated 641 runtime instances. The quality settings, source vegetation and streaming implementation are unchanged.
- GitHub Actions `godot-android.yml` gates the new asset and runtime checks before packaging/signing/publishing.

Still requires actual Windows and Android visual inspection for neck seam, head facing, fur appearance, death pose and frame rate; smoke tests validate compatibility and behavior, not visual aesthetics. Existing uncommitted `front_menu.tscn`/`project.godot` edits are not part of this release.
