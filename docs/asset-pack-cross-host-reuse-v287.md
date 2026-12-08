# Cross-host Android character-pack reuse — v0.3.287 (2026-12-08)

## Observed issue
Release v0.3.286 generated a 609,288,228-byte Android character PCK and made clients with v0.3.285 assets download approximately 0.61 GB again. The previous v0.3.285 Android manifest pointed at the v0.3.282 character pack (609,355,896 bytes).

Both releases listed 314 character sources. Their recorded source fingerprints differed (v0.3.285: `b7185842...`; v0.3.286: `944d4fd1...`). A comparison of the published v0.3.282 source commit with the current main branch found **no committed differences** in approved assets, their import definitions, source mobile textures, mobile texture manifest, project settings, release policy, or pack-export rules. The Godot engine pin remained 4.5.1. The fingerprint difference therefore did not establish that a source asset had changed; a cross-host import/build difference is suspected but was not isolated to a specific file.

## Fix
The local-first pack planner may reuse the original Android character pack referenced by v0.3.285 only when all of these conditions hold:
- The old content entry specifically references the published v0.3.282 character pack.
- The approved character source count still matches.
- Every tracked asset/import/export input listed in `PACK_INPUT_PATHS` matches v0.3.282's Git tree, including source mobile textures and generated ground.
- The checked-in worktree has no modifications to those inputs.
- The original and current workflow Godot engine pins agree.
- GitHub independently verifies the historical release asset filename, size and SHA-256 digest.

Any failed check uses the normal fingerprint comparison and rebuilds changed packs. Existing original GLBs, skeletons, textures, import rules and prior releases are unchanged. The fix includes `scripts/test_portable_pack_migration.py`, which rejects source modifications and engine changes.

## Acceptance
Before publication, `plan_content_reuse_v221.py v0.3.286` selected:
- Android characters: v0.3.282 (reuse)
- Android environment: v0.3.281 (reuse)
- Windows characters: v0.3.286 (reuse)
- Windows environment: v0.3.281 (reuse)

No new content PCK should be uploaded in v0.3.287. A new signed Android APK and Windows package are still required for the version change. Device-side download/caching behavior requires a physical Android test after publication.
