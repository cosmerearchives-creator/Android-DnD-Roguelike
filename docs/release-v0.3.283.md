# Forests of Hell v0.3.283 — Android HUD rollout

## Approved changes

- Mobile landscape now renders the same compact centered health, mana, active attack, action and bonus-action HUD used on desktop.
- Mobile Inventory and Pause buttons are raised 100 viewport units from the bottom-center area. Keep the other mobile buttons and joystick in their current positions until the user tests the layout on their phone.
- Remove redundant mobile top-left large status panel and duplicated clock text while preserving the separate shared Essence display.
- Preserve existing touch input mappings and PC HUD behavior.
- Android updater requests the latest manifest with a unique cache-busting query parameter and no-store/no-cache headers. When the server reports the installed version, its status shows both build codes rather than an ambiguous message.

## Release policy while away from home

For each user-approved update, run local Godot validation and export on Stormfather, increment versionName and versionCode, publish signed Android APK and Windows executable ZIP to GitHub Releases through the existing CI pipeline, verify release metadata and assets, and leave previous releases and local saves intact. Never call local-only source or PCK exports a published phone update. Physical Android touch-layout alignment is intentionally deferred until the user reviews the v0.3.283 screen.

## Test coverage

- Godot mobile shared-HUD smoke checks Inventory and Pause remain separated, above the action bar, and retain the existing controls at a 1536 x 708 landscape viewport.
- Existing PC and gameplay regression suite.
- Published Android/Windows versions must be 0.3.283 (code 304), newer than v0.3.282 (code 303).
- GitHub Actions must publish release APK, Windows ZIP, character content packs and update manifests; installation on a physical phone remains user-verifiable.
