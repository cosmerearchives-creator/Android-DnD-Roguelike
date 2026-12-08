# Forests of Hell v0.3.288 — Mobile first-person and Vae story pass

2026-12-08. Approved by user for the next published Android/Windows build.

- The in-hub Vae and opening-story portrait now use the verified retargeted `Idle_10` clip, preserving all original 28 Vae bones and animations. The 3D portrait faces the player/camera, rather than rotating 180 degrees away.
- The New Character/New Game route clears the narrative progression markers, previous quest run and elapsed-day save before the opening, restoring Day 1 at 8:00 AM. Enter Hub continues existing progress. Character records, inventory, shared Essence, downloadable asset packs, graphics preferences and prior character backups are retained.
- Mobile landscape HUD has a `1ST/3RD` camera toggle beside the zoom controls. Existing first-person eye-height, perspective, skinned head-occlusion, camera preferences, player facing and movement have been reused on Android. Right-side viewport drags move the camera without stealing movement-joystick and attack-button touches. Returning to third person retains the existing orthographic zoom.
- Character switching clears the prior first-person mesh cache and rebuilds it for the newly active user-provided model, avoiding stale mesh references.

Acceptance checks: Godot 4.5.1 headless import/parse; `tests/mobile_v288_first_person_story_cli.gd` confirms story/time reset, Vae idle/facing, mobile perspective/eye height/look/toggle and third-person restore; `tests/mobile_v284_ui_smoke_cli.gd` confirms touch button geometry; `tests/story_v285_preflight_cli.gd` confirms story and zoom regression; `tests/hub_party_local_smoke_cli.gd` confirms switching. These tests are added to the local release pipeline, with physical Android touch/visual review still pending.

No new models, textures, skeletons or content packs are introduced. Signed Android APK and Windows ZIP should be built and verified on Stormfather and published without re-uploading unchanged packs.
