# v0.3.250 — Correct synthetic 3-second checkpoint assertion

- v0.3.249 production CI run `46633674039` passed the early Godot tests, including the prior jump regression, but failed `world_checkpoint_v235_smoke.gd` at line 44 in `Import and export both platforms`.
- The test forced `Time.get_ticks_usec() - 4,000,000`, then wrongly asserted that runtime telemetry was exactly 3 seconds. The runtime correctly recorded 4 elapsed seconds while assigning the stage `gameplay 3s` (the most recent checkpoint threshold). The failure was in test expectations, not production telemetry.
- The synthetic test now uses an elapsed offset of 3,200,000 microseconds to exercise the 3-second boundary. It still checks the exact stage and elapsed runtime, session provenance, and persistence. No runtime code, original models, texture quality, weapon damage, chunks, jump physics or content packs changed.
- Reproduced the failure locally, then verified the corrected checkpoint **twice**. Additional PC-run simulated-mobile gates passed: `android_mobile_performance_v236_smoke`, `android_world_full_startup_v232_smoke`, and `android_post_ready_v234_smoke` (all returned zero and their success markers); QA_FAILURES=0.
- CI/release and physical-device acceptance remain separately verified gates.
