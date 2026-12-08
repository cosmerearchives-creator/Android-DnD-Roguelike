# Forests of Hell v0.3.284 — Touch controls and Tactical Strike

## Mobile UI
- Inventory immediately to the left of the health/mana bar and Pause immediately to the right, bottom-aligned.
- Removed Abilities, Racial, Speed, Menu and Muted touch buttons; Pause remains available to open mobile settings.
- Removed the large translucent green control-area overlay and its gold separator. Individual button backgrounds remain.
- Attack Mode is replaced with Tactical Strike. Lock, Auto, Jump, Crouch, Attack and joystick remain.
- Fixed shared-HUD drawing clearing the Android touch hitbox map after drawing. This was the cause of the v0.3.283 unresponsive mobile buttons.

## Mobile Tactical Strike
- Tapping Tactical Strike enters a paused, touch-only targeting mode. Moving and combat stop until a valid strike is committed or targeting is cancelled.
- Switch between supported targeted attacks/spells using the action selector while paused.
- Tap a visible enemy or valid ground location to preview targeting, and tap STRIKE to confirm/execute. Cancel exits without consuming an action.
- Display spell range/area and mark potentially affected enemies for area actions. Actual execution and resource checks still use the shared combat runtime.
- PC Tab held QT mode and other Windows combat controls remain unchanged.

## Away-from-home publication
- Develop, export and test locally on Stormfather. Existing GitHub Actions still builds, packages, signs and performs release-gate tests on GitHub runners. GitHub Releases stores the published APK/ZIP and update manifests.
- Release v0.3.284, build code 305. Verify stable tag, signed APK, PC ZIP and latest manifest. Preserve saves and all prior versions.
- Physical Android touch testing and final alignment still require user verification.
