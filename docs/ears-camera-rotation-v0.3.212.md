# Forests of Hell — v0.3.212 ear rotation and creator camera

The v0.3.211 ear collection, two original user GLB sources, 66 original character bones, and 2048×2048 source maps remain byte-identical. The extra patch of head/skin attached to each ear in the screenshots is **original user model geometry**, preserved by the previous extraction.

## Creator input

- Drag with the **left mouse button** (or existing single-finger touch drag) to rotate the character horizontally.
- Use the **mouse wheel** to zoom.
- Drag up/down with the **right mouse button** inside the 3D preview to move the orthographic camera and its focal target vertically, constrained from 0.35 to 2.8 Godot world units.
- Removed the four left/zoom/zoom/right bottom camera buttons, retaining the original Back and Next buttons.

## Ears panel

- Choose None, Human, Standard Point, Elven, Goblinoid, Aquatic, or Bovine.
- XYZ +/- arrows move the entire ear pair in 0.01m increments. Fixed an existing bug: previously these arrows updated hair/beard only.
- Pitch (X), Yaw (Y), Roll (Z) +/- in 5-degree increments, -90..+90; Yaw/Roll are mirrored for the right ear, Pitch shared.
- Reset XYZ, Reset Rotation, Scale and Spacing remain independent. Each style saves XYZ, size, spacing and rotation in appearance.cfg.
- Left and right ear pivot around their innermost bounding-box edge, with geometry counter-translated so a zero-angle ear is **exactly** at its old v0.3.211 position. Original meshes, UVs, materials, imported PBR textures and bone maps remain unchanged.

## Verification and limits

The 1673×940 Ears screenshots were rendered with Godot 4.5.1/GTX1080Ti OpenGL and visually checked for layout. All 16 local Godot regressions passed with FOH_TEST_PC=1; five generated known unrelated headless dummy-renderer cleanup errors, despite successful assertions and exit codes. Physical Android and desktop interactive drag gestures, the final fit of every ear type and production APK/Windows release require separate acceptance.

The user fixed the unrelated Windows updater themselves; no updater code was modified in this release.
