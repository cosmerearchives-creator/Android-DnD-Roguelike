# v0.3.215 — Race appearance, Body ranges, attack animation and campfire

## User-authored source
The read-only source is the user's Google spreadsheet Sheet1 B12:G34 at https://docs.google.com/spreadsheets/d/1nFqm2qt6Qu8iTXvQCbHiSIaYe58EG6O_8LIOtZY9Wb0/edit. All 23 supplied complete appearance rows are copied into godot/race_catalog.gd with integer height bounds, six exact hex colors, sheet weight, frame and ear type. Seventeen top-level races and 19 subrace choices; 11 subraces without user-authored rows display ! and use their explicitly listed parent race's appearance without inventing values or abilities. The left and right creator panels reuse original PSD assets.

## Appearance behavior
Selecting a new race/subrace rolls an inclusive integer height and selects uniformly from the six user-supplied skin tones, applies the row's ear style, weight and frame, and reflects the data in the Body and Skin Tone controls. Six preset slots are enabled for selected race, alongside the two existing independent custom colors. Per-race cached customizations, last selected subrace, all hair/beard/ear position/scale/rotation fitting, and existing save data are preserved. All characters currently use the existing user-supplied female66-bone skeleton; no male skeleton or new bone map was fabricated. Race-specific D&D abilities remain future work.

## Body range
Height 30-120 inches (2ft6 to10ft), frame.25-2, weight40-300 lb across UI, settings, model and world scaling. Creator auto-framing follows height, mouse wheel explicitly overrides automatic zoom. Extreme combined width/weight uses existing nonuniform mesh scaling and can appear exaggerated; no new custom anatomy morph was invented.

## Attack animations
In enemy_spawner.gd the fixed0.48 visual cutoff ended Goblin Warrior and Twig Blight attacks early. The original Goblin Axe_Spin_Attack is2.5s and Twig Attack_Claw_01_BackSwipe2.366667s. Both are played fully at 2.5/1.5 and2.366667/1.5 speed respectively, so every original keyframe plays before the current1.5s gameplay attack interval expires. Idle/walk do not interrupt. Original attack damage/hit rolls and 2014 rules unchanged. Fire Beetle retains original 0.48 physical lunge because no dedicated bite clip is supplied.

## Campfire
User supplied 30-mesh GLB retained: one original wood mesh +29 flame cards, 63 original animation channels, original ten2048x2048 HD maps unchanged. Only fire_part_05, fire_part_011 and fire_part_013 have broken missing static0.01 scale. They have no scale animation tracks; apply runtime scale0.01 after the animation first frame. Eight playback samples confirm widest flame<=1.17m and original log width around1.37m unchanged. An OpenGL in-world capture shows a contained animated campfire alongside the tavern.

## Tests / assets / release
Focused Race, Body, imported combat animation, campfire full-loop and world smoke tests pass, plus the previous17/17 Godot regressions. NVIDIA GTX1080Ti/Windows OpenGL capture screenshots are outside repository in G:/ChatGPT Projects/Forests of Hell/Creator Review/v215_*.png. Source textures, user rigs and bone mappings untouched. Original live appearance.cfg backed up privately to G:/ChatGPT Projects/Forests of Hell/Appearance Backups/appearance-before-v0.3.215.cfg, SHA256 A828EE319E95305C06617BF2D485A1CE01BEA25A4D23B9DA08C25DFA265EAD02, restore exact after tests. Android/Windows production artifact and update manifest verification recorded separately after CI.
