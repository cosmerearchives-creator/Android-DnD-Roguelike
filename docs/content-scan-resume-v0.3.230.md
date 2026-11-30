# Forests of Hell v0.3.230 — Stop repeated startup scans and recover completed downloads

Date: November 30, 2026. Scope: downloadable content startup/download integrity handling. Version `0.3.230` / code `251`.

## What is known

The user reported that the Android game terminates before the game loads, and starting again repeats the content scan. The v0.3.228 Android release and Windows release were successfully published. **There is no connected Android phone/ADB logcat or native crash trace to prove the exact crash cause.**

The previous `asset_pack_installer.gd` synchronously called `FileAccess.get_sha256` for every downloaded content pack on **every launch** from the Android main/UI thread. The current manifest has six packs totaling about **2.06 GB**. Full-file SHA read time on a phone can stall the main thread, especially during launch. The same synchronous hashing occurred when a download completed. HTTP 206 resume also copied its entire downloaded remainder synchronously on the main thread. A fully downloaded `.part` file surviving an interrupted launch was incorrectly **deleted instead of verified and recovered**; this could force an unnecessary large redownload. These are verified code defects/performance risks, although an ANR or OOM on the user's particular phone is not yet confirmed.

## Runtime implementation

- Use `user://assetpacks/verification-cache.cfg` to remember each pack's already-confirmed SHA-256 digest together with size and file modification timestamp. On subsequent launches, unchanged previously verified files receive quick metadata checks rather than another multi-gigabyte hash; any size/timestamp change forces a new full SHA check. Source download SHA verification is not bypassed for changed or new files.
- Existing packs without a verification receipt are checked on **one background worker thread**, with cancellable streaming SHA-256 in **1 MiB buffers** rather than monopolizing the main loop. Main-thread progress displays each verified pack; verified proofs are persisted **after each pack** to survive another interruption mid-scan.
- HTTP 206 resumed-content concatenation, HTTP 200 ignored-Range replacement and final SHA-256 validation now happen on a worker thread. The UI continues to render while the download is assembled and checked. Corrupt or incorrect-length downloads are rejected; verified content and previous saves are preserved.
- A fully received `.pck.part` left by a prior interrupted run is **verified locally** and promoted into the cache, **not discarded and re-downloaded**.
- On successful verification, packs retain the SHA-256-based filenames, content manifest URL expectations, and original Godot `ProjectSettings.load_resource_pack` behavior. Existing full-resolution GLBs, animations, original textures, UVs and user-supplied bone maps are untouched.
- `user://assetpacks/startup-checkpoint.cfg` contains small startup stages (verifying, scan_complete, verifying_download_*, mounting_*, content_ready) and time. An interrupted verifying/mount stage is reported in the next scan UI and Godot log, helping identify where an Android session stopped.
- Stop/cleanup semantics cancel background hash reads and join the worker before its owner is freed. The source `user://` equipment, appearance, hero, and inventory saves are not modified or cleared by this change.
- This complements the independently published v0.3.229 *world-loading* mitigation that stages scenery, ground cover and enemy creation on Android and records world-load phases.

## Verification and remaining uncertainty

- `godot/tests/content_scan_v229_smoke.gd` passed: hashes an existing pack once in a background thread, persists proof, skips SHA on a later launch, rejects changed files, handles missing packs.
- `godot/tests/content_download_resume_v229_smoke.gd` passed: recovers a fully downloaded `.part`, resumes HTTP 206 fragments, handles HTTP 200 ignoring Range, rejects an equally sized corrupted pack.
- Existing `content_bootstrap_v218_smoke.gd`, `android_world_boot_v229_smoke.gd`, head/skin/material, gender/rig, mobile UI, enemy spawn, ground cover and tavern checks passed locally in isolated Windows Godot 4.5.1 runs — 12/12 selected suites. Added both content tests to strict Linux GitHub Actions validation.
- The actual Android device crash is **unverified** until the signed APK runs successfully on the user device. If it still closes, the new scan stage shown on the screen and the already-added Android world-menu note can differentiate content checksum/mount from world scene loading. Obtain device logcat if possible, without clearing existing downloaded packs or saves.
- The published release, APK signature, Windows archive and updater manifests must be verified from GitHub Actions separately. Never treat local headless tests as proof of Android runtime success.

No existing `.pck` content files are deleted merely to recheck a pack, and no original appearance model, source asset or bone map is replaced.
