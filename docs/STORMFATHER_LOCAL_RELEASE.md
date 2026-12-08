# Stormfather-first release publishing

## Intended workflow (Windows/Android, Godot 4.5.1)
For ordinary game updates, Stormfather must perform source verification, Godot import,
character/gameplay regression tests, incremental content-pack planning, compact APK
and Windows export, packaged-game validation, Windows ZIP creation, Android production
signing, and SHA-256 updater-manifest generation. Only the resulting verified release
assets are uploaded using the GitHub CLI. GitHub Releases remains the download and
update-check endpoint.

The full GitHub Actions build is a manually invoked fallback for independent
diagnostics, not the normal publish path.

## Commands on Stormfather

In the project directory, after the next version's source changes are committed
and pushed to main:

    powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/local_release.ps1 -Mode Publish

Build and verify an existing version without uploading it:

    powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/local_release.ps1 -Mode Build -PreviousTag v0.3.284

Build mode runs the full validation and production signing process without
uploading anything. No signing or packaged-game gates can be skipped.

Published versions are immutable. The command stops if its tag already exists.
All tracked files must be committed. The release command also confirms the
commit exists on origin/main before publishing.

## Required private signing configuration

The recovered *production* PKCS#12 key stays on the Windows machine, outside
the repository:

    %LOCALAPPDATA%\ForestsOfHell\SigningRecovery\forests-production-signing.p12

The corresponding Windows-user DPAPI-encrypted password and private
release-config.json are stored in %LOCALAPPDATA%\ForestsOfHell\Release
as signing-password.dpapi and release-config.json. The private files are
never uploaded or committed.
The signer checks the exact production certificate SHA-256 against the installed
Android release identity. A match to a debug certificate is never accepted.

Signing and release upload are blocked if these credentials are unavailable.
Never fabricate a replacement keystore or change the Android package name.

## Release tests and data handling

- Run full verify_current_baseline.py plus the relevant specific mobile,
  character, and portal integration checks.
- Use an isolated APPDATA/LOCALAPPDATA for tests; real gameplay saves and
  persistent character items must remain unchanged.
- Preserve existing Godot engine and import caches for incremental builds.
- Validate changed content packs and reuse unchanged packs at their original
  published URLs after checking the historical SHA-256 and asset size.
- Cache unchanged Windows PCKs locally for packaged-game testing. Reused PCKs
  must not be uploaded again under the new release.
- Check ZIP, signed APK, app identity, version, digest, and both update manifests.
- Confirm hosted release asset sizes and the GitHub releases/latest manifest.
- Restore original source export presets and manifest after the build even if it
  fails. Preserve previous dist outputs under dist/local-release-archive.
- Do not run a recurring build watch or publish automatically just because
  source code was pushed.

## Fallback / recovery

The GitHub workflow .github/workflows/godot-android.yml remains installed but
is triggered manually. It can independently rebuild and test the game when a
local release fails or extra clean-room evidence is required. To publish via
that fallback, use a workflow dispatch with publish=true and review signing
and provenance checks first; no existing release tag will be overwritten.

Any failed gate must leave the release unpublished. A successful local release
does **not** mean physical Android touchscreen tests have been completed.
