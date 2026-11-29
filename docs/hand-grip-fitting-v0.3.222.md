# v0.3.222 — Finger-grip fitting on the original supplied hand bones

## Scope and acceptance

The player requested an editable finger grip so held weapons do not merely clip through an open fist. This is an extension of the existing Equipment Fitting Room and original per-weapon/hand/clip fitting profiles. The original supplied 66-bone `female_no_race_base.glb` and every provided bone mapping, complete animation and weapon GLB remain unchanged; no substitute rig, IK skeleton, texture conversion or downscaling was introduced.

## Rig and fidelity gate

- Original player source: `godot/assets/female_no_race_base.glb`, SHA256 `739554a67c1a3d7be2b591f965751b8a41ab8f29aa1fccdc5d13eef8b19655f8`.
- Original weapon animation source: `godot/assets/weapon_animations/animation_package.glb`, SHA256 `6e89ff3eb2093a8444b507b19eae0103ea756db3e47de47b3f1ad62255402266`.
- 66 existing bones include 40 finger joints (five fingers x four per hand); the first three bones of each finger have verified skin weights (30 deforming joints total). Fourth fingertip/end joint is preserved unchanged.
- All 40 original joints must exist for the modifier to activate. No missing bones are inferred, mapped to substitutes or created. Nothing in the original mesh, texture, bone rest pose, source maps, or authored tracks was changed.

## Implementation

- `godot/weapon_hand_grip.gd`: post-animation `SkeletonModifier3D` controls the original 3 deforming joints per finger and retains source animation as the base pose; runtime idle/attack clip switching reuses the same modifier. Each hand is independent, activated only by an explicitly enabled saved profile. Defaults are disabled to preserve existing visuals.
- `equipment_fitting_room.gd`: new Hand Grip panel with enable toggle; Thumb, Index, Middle, Ring, Pinky sliders; Spread and Thumb Opposition; Open, Standard and Tight presets; dedicated Save hand grip button. Saved separately from existing XYZ/Pitch/Yaw/Roll/Scale to avoid accidental overrides.
- `weapon_fit_profiles.gd`: save/reload enabled state, normalized 0–1 curl values, spread, opposition, and optional clip-specific grips in existing `user://weapon_fits.cfg`. Exports `grip` and `clip_grips` in the existing `user://weapon_fit_export.json`; unaffected old profiles remain supported.
- `weapon_catalog.gd`: creates/reuses a single modifier under the original Skeleton3D during weapon mount. Applies the correct hand-specific and optional clip-specific settings during `apply_fit`, already called by player and hostile humanoid animation state transitions. Unequipping clears the active finger modifier and restores the authored open-hand animation pose. Two Handed remains primary right-hand grip only; no fabricated secondary-hand IK.

## Evidence

- Local Godot 4.5.1 import exited 0.
- `tests/weapon_grip_v222_smoke.gd` passed: exact 66-bone rig, 40 original finger joint names, default disabled, both hands, all three presets, effective base/clip grip persistence, exported JSON, runtime clip switching and unequip pose reset. Success marker `WEAPON_GRIP_V222_OK`.
- Legacy `tests/fitting_room_v220_smoke.gd` passed unchanged, including saved XYZ transforms, animation playback rate, 37 categories and stable axe Roll anchor.
- NVIDIA GTX 1080 Ti OpenGL3 GPU test `tests/weapon_grip_v222_gpu_capture.gd` passed with live modifier callbacks. Screenshots `G:/ChatGPT Projects/Forests of Hell/Grip Release Prep/{grip_open,grip_tight,grip_tight_late}.png`; open vs tight deforms visible hand; tight and 120 frames later are pixel-identical in the hand crop (no cumulative curling).
- Original user `weapon_fits.cfg` backed up before tests and restored after test exactly: SHA256 `750528eec84e89ce0355ff5e69cf46d372648b9ac6da66478a92603cadadcc61`.
- CI workflow now includes strict grip success-marker gate; signed release/export and actual installed Windows/Android tests must be evaluated separately.

## Known limitations and follow-up

This is *manual* curl control, not automatic geometry-contact detection. To achieve a convincing hold, users still need to position a weapon handle inside the authored palm and inspect each selected finger. Global Spread and thumb opposition are separate from individual finger curl, and the rotation axes were judged from the actual visible grip; variants with unusual geometry still need manual fitting. A two-handed secondary grip and IK constraint remain unimplemented pending verified compatibility and supplied assets. No unrequested changes to existing source skeletons, animation maps, texture resolution, or previously saved profiles.

## Publication state

Source is implemented and locally tested. Version target v0.3.222 / versionCode 243. **Do not claim published until the signed APK, Windows ZIP, live update manifests and GitHub Actions success are verified.**
