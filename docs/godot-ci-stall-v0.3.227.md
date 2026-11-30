# Forests of Hell v0.3.227 — Godot CI stall diagnostics and recovery

Date: November 29, 2026. Scope: GitHub Actions build pipeline only. No original skeleton, bone mapping, PBR texture, mesh, character appearance, or runtime mechanic changed.

## Observed failure mode

- Workflow: `.github/workflows/godot-android.yml`.
- Run: https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/actions/runs/46318637249
- Commit: `1b47b0c6e6623c5859e1433d4e9054fd9587a2ff`, version `0.3.226` / code `247`.
- The GitHub API still reported the workflow **in progress** rather than failed, while step **Import and export both platforms** remained active since **2026-11-29 22:38:16 UTC** (5:38 PM Eastern). It continued over two hours with no succeeding steps.
- GitHub's job-log download endpoint returned HTTP 404/BlobNotFound while the job was still running. Therefore **the exact command that stalled is not confirmed**. Do not claim the new head or the Linux runner caused the hang.
- Confirmed configuration discrepancy: the project and local testing use Godot **4.5.1**, and `godot/project.godot` declares feature `4.5`, but GitHub CI was pinned to **4.4.1**. This could cause import inconsistencies for the newly derived Godot resource. The version mismatch is verified; causality is unproven.

## Change to the build workflow

- Upgrade GitHub-hosted Linux Godot editor AND matching official platform export templates from **4.4.1** to **4.5.1**. Use the correct `editor_settings-4.5.tres` path, preserving SDK settings, package identity, signing and release handling.
- Increase editor/tool installation timeout from 8 to 15 minutes to accommodate downloads of matching export templates.
- Impose a **35-minute hard timeout** on the previously unbounded import/test stage.
- Import command has a **15-minute timeout** with a 30-second termination grace period, with explicit `GODOT_CI_IMPORT_BEGIN` and `GODOT_CI_IMPORT_OK` log markers.
- Run each of the 22 ordinary smoke-test scripts through a named wrapper with a **90-second timeout**, logs, an explicit error on nonzero exit/timeout, and rejection of reported Godot script/parse/assertion errors.
- Preserve the existing 11 strict validation suites with their original expected success markers; each gains a 90-second timeout and explicit start/success messages. Preserve the separate mobile geometry gate with a 90-second timeout. Add timeout for the final startup check.
- Preserve all prior releases and the reuse planner: unchanged content packs, production signing certificate, app ID, Android and Windows updater manifests, and original asset fidelity checks remain required.

## Evidence and limitations

- Verified revised Bash step syntactically with local Git Bash (`bash -n` exited 0) and counted 22 timed smoke-test commands.
- Tested on the Windows Godot **4.5.1** engine using an isolated `APPDATA`: `MODULAR_HEADS_V226_OK`, `CREATOR_GENDER_V225_OK`, and `MALE_FULLMAP_V225_OK` all passed with exit 0. Every original female (66) and male (82) bone preserved.
- GitHub runner uses Ubuntu, which cannot be completely reproduced by local Windows tests. **The corrected public release is not confirmed until the new workflow finishes, signs the APK, uploads Windows ZIP and APK and publishes all updater/content manifests.**
- If the next run times out, the CI output will identify which exact test/import command timed out. That result, not speculation, should drive any subsequent fix.

Release target: **v0.3.227 / versionCode 248** (increment to trigger a clean publishable build). Existing local modifications to `godot/front_menu.tscn` and `godot/project.godot` remain uncommitted and excluded.
