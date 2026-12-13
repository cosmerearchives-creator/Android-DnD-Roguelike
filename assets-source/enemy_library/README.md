# Enemy and random-encounter model library

Stock of models for later use. None are wired into the game yet.

- Originals: `E:\Amnesia Dimension Assets`. These copies are unchanged (checksums verified 2026-12-13).
- This folder is outside `godot/`, so Godot does not import these or put them in a build.
- The `.glb` files are **not in git** (listed in `.git/info/exclude`): about 680 MB, and the repository is public.
- To use one, copy it into `godot/assets/`, leaving the copy here untouched.

## enemies/

| Model | Bones | Clips supplied | Rig notes |
|---|---|---|---|
| Axe shield Skelly | 40 | none | Own rig (`Bone_###`) |
| Bear | 31 | none | Own quadruped rig, named bones |
| Boar | 37 | 10: alert, dead, idle fight, jump start/loop/end, run, walk forward/left/back | Own quadruped rig. Clips are named `wolf_*` |
| Giant Spider | 44 | none | Own rig. Clips come from `godot/tools/spider_clips.gd`: idle, walk, attack, death |
| Goliath Shieldmaiden | 22 | Running, Walking | Mixamo names, no finger bones. Same layout as Orog |
| Grung Monk | 61 | none | Own rig |
| Orog | 22 | Running, Walking | Mixamo names, no finger bones. Same layout as Goliath |
| Shadar-kai Shadow Dancer | 52 | none | Rig family A |
| Skeleton Skirmisher | 37 | none | Own rig |
| Tiger | 36 | 6: idle fight, walk, run, two attacks, death | Close to wolf (28 bones match). Clips are named `leopard_*` |
| wolf | 34 | 4: alert, dead, two idles. **No walk, run or attack** | Close to Tiger |
| Wood Woad | 54 | none | Own rig |

## random_encounters/

| Model | Bones | Clips supplied | Rig notes |
|---|---|---|---|
| clergyman 1 | 52 | none | Rig family A |
| Female Archer Adventurer 1 | 38 | none | Own rig |
| Female Battle Wizard | 32 | none | Own rig |
| Female Peasent 01 | 28 | none | Own rig |
| Goblina - Recurring | 52 | Running, Walking | Mixamo, same bone names as the game's character rig |
| Male Peasent 01 | 52 | none | Rig family A |
| Male Peasent 02 | 52 | none | Rig family A |
| Male Peasent 03 | 52 | Running, Walking | Mixamo, same bone names as the game's character rig |
| Peasent girl 2 | 93 | none | Own rig |
| Short Female Adventurer 1 | 42 | none | Own rig |

## Rig matching

- **Mixamo (Goblina, Male Peasent 03, Goliath, Orog):** bone names match the game's humanoid clips. Rest poses differ, so each needs retargeting and a look before use.
- **Family A (Shadar-kai, clergyman, Male Peasent 01 and 02):** identical bone names and parents, so one bone map should serve all four.
- **Other `Bone_###` humanoids:** one bone map each.
- **Animals:** none matches `wolf_quadruped.glb` (46 bones), which the shared quadruped clips require.
