# Incremental GitHub content-pack exports — infrastructure-only change

Date: 2026-11-29. Source build version stays **v0.3.222 / versionCode 243**. This work optimizes the GitHub Actions release workflow; it does **not** change Godot gameplay code, asset source content, original rigs, bone maps, textures, export fidelity, app identity, Android signing credentials or the published v0.3.222 release.

## Former behavior and new behavior

Previously, `.github/workflows/godot-android.yml` exported all six Android and six Windows content PCKs for every game update, then ran full Windows pack mounting, verified reuse metadata and removed unchanged rebuilds. This wasted Godot export CPU, temporary storage and I/O even when all historical content packs had the exact same source fingerprints. The existing installer already downloaded only changed content based on SHA.

Now `scripts/plan_content_reuse_v221.py` still computes full original-source/importer/generator fingerprint signatures and checks the published GitHub release assets' SHA256 and sizes, before any pack export. `scripts/export_changed_content_packs_v223.py` executes Godot `--export-pack` only for groups *not* in the verified reuse plan. The historic original release URL/SHA stays in the manifest for each unchanged group, and no local rebuilt copy is produced. `scripts/verify_incremental_content_v223.py` requires all 12 manifest entries, no local file for any reused group, and size/SHA agreement for every new PCK. `scripts/finalize_stable_content_v221.py` remains the established manifest writer; the original `prune_reused_pack_exports_v221.py` is no longer invoked in CI.

The original full compact-content pack mounting smoke test remains when all six Windows packs are freshly exported. If any are reused, `scripts/ci_incremental_pack_mount_v223.gd` mounts and SHA-checks only the newly exported Windows packs while the reuse planner separately verifies published historic SHA/size. This avoids downloading up to ~2 GB of historical assets into CI, at the cost of not repeating an *all-six-pack simultaneously mounted* check on every incremental release. All existing source asset rig/import/texture and gameplay tests still run. Runtime cached pack mounting remains unchanged.

## Separate lightweight CI

The production `Godot Android and Windows` workflow's automatic `push` trigger now requires changes under `godot/**`, `blender/create_character.py` or `version.properties`. A pipeline-only commit **does not** create or overwrite an APK, Windows ZIP or release tag. The new `.github/workflows/content-pipeline-checks.yml` runs on infrastructure-file changes and can also be dispatched manually; it uses `filter: blob:none` plus sparse checkout of workflows/scripts/version only. It runs Python offline reuse/change tests without downloading the giant `godot/assets` tree. The existing release `workflow_dispatch` functionality is retained; manual release attempts still need a *new* version for `plan_content_reuse_v221.py` to compare against an earlier tag.

**The full regular game-release pipeline still checks out original assets, runs Blender and imports full Godot source resources.** Those are separate optimization candidates and are not claimed solved. No source texture compression/downscale or skeletal edits are permitted as a workaround.

## Verification evidence

Local Python 3.11 fixture tests `scripts/test_incremental_pack_export_v223.py` passed for zero changed packs (0/12 exported), one changed pack on each platform (2/12 exported), all changed packs (12/12 exported), and negative corruption cases. All local new pack sizes/SHA are checked. Local Godot 4.5.1 parsed the new supplemental mount test and mounted a real temporary 22,892-byte test PCK alongside five manifest entries marked as remotely reused: `INCREMENTAL_PACK_MOUNT_OK changed=1 reused_verified_remotely=5`. All these fixture files were created outside the source repository. No original asset file or user save was modified.

GitHub-hosted CI for the new lightweight workflow and the **next actual gameplay release using the altered export path** are separate verification gates; record their outcomes before claiming end-to-end production success or any measured build-time savings.

## Known risks, regression gates and recovery

- A changed fingerprint, missing historical artifact or GitHub SHA/size mismatch must stop reuse and either rebuild only that group or fail if the published previous asset is inconsistently described. Never silently swap a pack's source SHA or fake a historical file.
- A mixed reuse/rebuild release cannot perform the original full six-pack mount smoke without fetching historical PCKs; the new test mounts and hash-checks all locally changed Windows PCKs, and the independent existing source rig and content installer tests remain. Validate actual installed Android/Windows pack mounting on a device as usual.
- GitHub pull/fetch of the tracked approximately 2.76 GB raw source library, Blender generation and Godot import still occur on full gameplay builds; this change targets PCK export work and standalone infrastructure checks.
- All previous publication/manifests remain untouched. If optimized export fails in the next gameplay release, restore the original 12-pack export commands **after preserving all original assets and signing identity** and re-run verification. Never mark a release published until its signed artifacts and two live updater manifests match the exact code SHA.

## Independent infrastructure CI verified (2026-11-29)
GitHub Actions run 46296161393, https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/actions/runs/46296161393, completed SUCCESS on infrastructure source commit 4bf5314df41229c32f8cc051e3f8b8a4b51d20b5. The lightweight job passed partial/sparse asset-free checkout, mocked 0/2/12 content pack selective export cases, manifest and checksum corruption gates, and independent workflow trigger assertions. The normal Android/Windows release build was NOT triggered; the GitHub latest public game release remains v0.3.222 (release source b885756a31771007d65e50fb0c1040111ab48a99), and local version.properties remains v0.3.222/code243. Production measurement of the shorter asset-export stage awaits the next gameplay release; mixed-pack full historical combined mount is intentionally replaced by per-changed-pack smoke plus historical SHA/size checks. No gameplay, original assets, skeleton, texture, shader, bone map, save, signing or updater changes were made.
