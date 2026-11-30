# v0.3.231 - Restore CI after staged Android world startup

The v0.3.230 GitHub Actions run 46421531587 failed after successful Godot 4.5.1 import in its first lean_cast_smoke.gd test with LEAN_CAST_SMOKE_FAILED: Enemy goblin not using shared walk. The old world combat smoke assumed the retired Goblin Warrior and immediately initialized enemies, while the actual game now uses staged Android startup and original 66-bone female Hostile Adventurer NPCs with shared Movement_WalkMale_01_Standard, scimitar and layered attack. Updated only the test to use the normal spawner setup API when production mobile staging defers it, to validate the current hostile, skeleton/clip/weapon/layered animation/facing, and 2014 5e combat HP/AC/targeting; legacy Goblin Warrior Bestiary/unique axe animation still tested. 22 ordinary CI scripts and 16 strict/mobile scripts, 38/38 total, passed in isolated Windows Godot 4.5.1. No runtime game code or assets, skeletons, textures, UVs or animations changed. v0.3.231 code252 is pending GitHub CI Android/Windows release confirmation; the reported Android handset startup crash still requires real-device confirmation. Details: docs/ci-lean-cast-recovery-v0.3.231.md.

## Verified failure details

- Run: https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/actions/runs/46421531587
- Step: Import and export both platforms; editor import succeeded.
- First CI regression failed: LEAN_CAST_SMOKE_FAILED: Enemy goblin not using shared walk.
- Old test tried to spawn retired runtime Goblin Warrior without waiting for Android-staged spawner setup.
- Test now uses normal enemy setup for the test fixture and verifies the real Hostile Adventurer with the existing 66-bone skeleton, movement clip, scimitar, layered attack and expected 11 HP/AC 12; Bestiary Goblin Warrior preserved.

## Local verification

- Ordinary CI scripts: 22/22 PASS. Logs: Workflow Pipeline QA/v231-ci-ordinary.
- Strict and mobile CI scripts: 16/16 PASS with exact success markers. Logs: Workflow Pipeline QA/v231-ci-strict.
- No runtime game source or supplied art asset edited; only test, version, documents.
- Official Linux workflow, signed Android/Windows releases and real phone crash remain unverified until checked.
