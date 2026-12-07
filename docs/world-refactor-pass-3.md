# World refactor pass 3 — movement and camera

world.gd reduced from 4,708 to 4503 lines (205 fewer; initial baseline 5,038). This is a behavior-preserving extraction, not a new movement/camera design.

## Ownership

- world_player_motion.gd owns the existing movement step, desktop keys/mobile stick, movement-speed and condition application, collision/portal step-up, movement noise and opportunity-reaction callbacks, grapple dragging, crouch stance synchronization, facing and locomotion/layered-animation updates.
- world_player_camera.gd owns the existing source-head/torso framing, first/third-person switching, runtime first-person mesh filtering/cache/restoration, saved camera preferences, wheel zoom/FOV, mouse look and per-tick desktop/mobile camera positioning.
- world.gd remains the tick coordinator. Clock/status updates precede movement; scenery/enemy/target updates follow movement; facing/animation then camera run afterward, in the original order. Action dispatch, combat rules, jump initiation, HUD, pause routing and shared save-compatible state remain in world. Existing camera/step/crouch methods and first_person_meshes read accessor preserve current callers/tests.

No supplied model, rig, animation, bone map, texture, grass shader or gameplay balance changed. The existing first-person runtime mesh filtering is preserved exactly and restores the original mesh objects when leaving first person.

## Validation

- Compared all eight extracted helper bodies and all three movement/animation/camera blocks against the actual pre-pass source, normalizing only host qualification and dynamic inference. All eleven match (body-equivalence.txt).
- Focused movement/camera regression passed headless and NVIDIA graphics: MOTION_CAMERA_REFACTOR_RESULT failures=[]. Covers mobile stick/sprint threshold; desktop W relative to camera yaw and Shift sprint; hide/manual crouch and speed; standing/defeat movement restrictions; existing jump; mouse-look/pitch limits; wheel distance and first-person FOV; first/third-person projection/framing; cache reuse/original mesh restoration; mobile camera offsets; unchanged original rig count. Injected held-key events require Input.flush_buffered_events before polling; initial fixture-only failures without flushing are retained in diagnostic logs.
- Continuation gameplay integration passed headless and NVIDIA: CONTINUATION_RESULT failures=[]. Includes targeting/Q/Tab/camera restoration, spell costs/effects, hotkeys, fitting and portal stair walking. Logs in sibling Continuation directory: motion-refactor-integration2.log, motion-refactor-gpu.log, motion-camera-focused2.log, motion-camera-focused-gpu.log.
- Camera source-height test passed for actual Gnome 58-bone derived rig and Shifter 28-bone original rig. Existing historical fixture was copied to local QA and its stale Gnome 28-bone expectation adjusted to the current 58-bone asset. Source camera heights matched original head poses, and first/third-person framing matched the expected eye/torso height (source-camera.log).
- Godot 4.5.1 final editor/import passed (import.log), and git diff --check passed.
- New packaged full game menu/creator/hub/inventory/dummy attack/save/reload check: see package.log. This report is finalized only after its RESTORED_GAMEPLAY_PASS marker and exit 0 are checked.

## Delivery and remaining limits

Local package World Refactor Pass 3, PCK 648007268 bytes, SHA256 A048DC0244522BE83B24E66DD90053586B2B9833C85EA436FC13B8B634BBFA37. Existing compatible EXE reused unchanged. Standard Play Forests of Hell.cmd selects this package, preserving Playtest Profile and earlier builds.

Existing Godot shutdown ObjectDB/RID/resource warnings remain, as does the missing compatible test-cleric casting clip. Physical Android and exhaustive manual camera/animation acceptance remain unverified; engine tests simulate both control paths. No GitHub changes, commit, push, updater release or version bump. Version stays 0.3.280/build301 and main HEAD stays d20db71.

Touched production files: world.gd plus new world_player_motion.gd and world_player_camera.gd. New regression fixture tests/motion_camera_refactor_smoke.gd/.tscn. Current shared state remains on world for compatibility; this is not a claim that every movement-related field has moved. Continue one focused world extraction per pass.
