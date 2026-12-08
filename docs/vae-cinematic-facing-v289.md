# Vae cinematic orientation correction — v0.3.289

2026-12-08. The v0.3.288 opening cinematic visibly showed Vae in profile even though its regression asserted `rotation.y == 0`. This test did not actually verify where the imported geometry faced.

## Verified cause and correction

On Stormfather, eight GPU-rendered screenshots of the actual imported Vae model (yaw 0, 45, 90, 135, 180, 225, 270 and 315 degrees) showed that her source mesh points toward **local +X**, not local +Z. As the portrait camera looks toward her from the world +Z side, its scene root must turn **-90 degrees** around Y to show her front.

Only `godot/story_cinematic.gd` changes the cinematic root rotation. It preserves the original GLB, 28-bone skeleton, retargeted `Idle_10`, and existing hub orientations and controls. No pack source or import settings change.

## Verification

- Rendered Godot 4.5.1 Compatibility/Vulkan-independent OpenGL preview on Stormfather's NVIDIA GTX 1080 Ti for the original 0-degree profile and eight candidate rotations.
- Inspected GPU captures after the -90-degree fix at 0.2, 1.0 and 2.0 seconds into `Idle_10`, with the actual opening dialogue text. All show Vae's torso/front toward the audience, not the side profile seen in v0.3.288. Hair/headgear obscures some of her face; this asset geometry remains unchanged.
- `godot/tests/mobile_v288_first_person_story_cli.gd` no longer accepts any arbitrary zero-degree angle. It verifies the imported source's +X-facing vector aligns horizontally with the portrait camera by a dot product of at least 0.95, and confirms `Idle_10` remains active.
- Isolated mobile New Game, day reset, camera toggle and touch-look test passes after correction. Full release gates and signed package verification run through Stormfather's one-take coordinator.

Physical Android appearance is not independently tested until the installed build is reviewed on the phone. Existing content packs are expected to be reusable.
