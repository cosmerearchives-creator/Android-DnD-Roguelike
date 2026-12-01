# v0.3.249 — CI jump collision regression correction

- v0.3.248 workflow run 46630798845 failed in the `Import and export both platforms` step when `res://tests/lean_cast_smoke.gd` reported `Jump test could not establish ground contact`.
- The previous test called `CharacterBody3D.move_and_slide()` twenty times in a single idle frame. In headless CI this was not a reliable physics synchronization, so the jump assertion could fail without indicating a production physics defect.
- The smoke test now positions the test player 2.5 m above the real unchanged ground collider, advances engine `physics_frame` during up to 160 ticks, applies gravity using the configured physics tick rate, and still requires actual `is_on_floor()` before testing the full jump impulse and one-second cooldown. This is a test-only correction; no world collision, jump gameplay, enemy AI, art, content packs, or original animations were changed.
- On Stormfather, all seven targeted regressions passed: `lean_cast_smoke`, `unified_menu_v244_smoke`, `chunk_streaming_v244_smoke` (simulated mobile), `android_mobile_performance_v236_smoke`, `mobile_diagnostic_modes_v248_smoke`, `head_face_colors_v247_smoke`, `hair_scalp_v248_smoke`. `QA_FAILURE_COUNT=0`.
- CI publishing and device testing must be verified separately.
