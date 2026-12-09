# Forests of Hell mainline adoption of Lite performance experiment (2026-12-09)

## Authorization and scope
User requested that the existing Forests of Hell GitHub repository's `main` branch and normal game follow the tested Lite project, rather than maintaining a separate Lite package. This is a mainline performance source integration, not publication of the Lite debug-signed APK.

## Mainline implementation candidate
- Based on the last verified main commit `8fbdd5ea992c596834c629ea4e93077cd0924efd` (v0.3.299); retains all its gameplay, scripts, documentation, and the Duskbound Aasimar/Oathblade assets.
- Integrates 159 optimized GLBs from the Lite experiment. Their SHA-256 values and byte sizes are recorded in `scripts/release_approved_lite_models_v300.json` and the local-only `lite-tools/migration_main/optimized_glbs.json` manifest, and the optimized bytes were independently backed up there before the mainline restore. The original full-fidelity files remain in the unmodified `ForestsOfHellSource` working directory and the repository's v0.3.299 history.
- Adds the experimental 15-second FPS/draw/triangle diagnostic overlay in hub and expedition, reversible scenery/shadow/enemy-animation benchmarking controls, render scale, VSync and FPS cap, and their UI entry points. FPS shows by default on Android until changed in settings. Benchmark controls can intentionally interrupt simulation and must be reset after tests.
- Preserves original Android application identifier `com.cosmerearchives.dndroguelike`, original app name, stable signing identity and automatic-update pathway. The Lite-only `com.cosmerearchives.dndroguelike.lite` test identifier and debug signing are **not** used.
- Original model sources, rig/bone-map source references and all animation source files are retained. The Lite optimizer previously reported 161 successful assets in its separate experiment; **this mainline change modifies 159 tracked GLBs**. Two newer v0.3.299 Duskbound files missing from the Lite snapshot were preserved unchanged, and the original Unknown Aasimar source GLB was restored to satisfy its immutable rig/provenance gate.

## Validation gates and remaining risks
- The mainline working tree and optimized bytes were verified at integration, but **on-device performance, visible quality, prolonged gameplay, signing/updater compatibility, and production publication are not assumed**.
- A clean Godot 4.5.1 editor import initially crashed with Windows exception 0xC0000005 while the import cache was being rebuilt. This same Godot fault signature also occurred in earlier unrelated local sessions, so it is not attributed to any particular model without further evidence.
- Run editor import and the `res://tests/lite_performance_diagnostics_cli.gd` smoke, plus existing regression, asset provenance, Android and Windows export gates; do not promote to published until the one-take coordinator reports `PUBLISHED_VERIFIED`.
- Physical-device FPS comparison and save/update verification remain pending even after successful host-side publication.
