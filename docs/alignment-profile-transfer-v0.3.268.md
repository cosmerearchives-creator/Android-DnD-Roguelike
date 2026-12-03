# v0.3.268 — Alignment profile import/export

## Purpose
Allow phone-authored head, hair, beard, ear, weapon, grip and animation fitting adjustments to be transferred safely between Android and Windows, then reviewed for inclusion in future shared defaults. The user's save data is never automatically uploaded or synchronized.

## Implementation
- New `Alignment Profiles: Export / Import` entry in the main menu and Equipment Fitting Room.
- The interface exports a single checksummed JSON profile (`forests-of-hell-alignment` schema 1). It includes verbatim ConfigFile text (with Godot Variant types intact) for whichever saved files exist: `appearance.cfg`, `weapon_fits.cfg`, `weapon_grip_anchors.cfg` and `equipment_fitting_presets.cfg`.
- All appearance data is retained, including per-gender, per-style, per-race and per-subrace snapshots. Weapon fit fields include position, rotation, scale, animation clip speed, clip-specific transform and all grip/wrist parameters. These are **fitting values only**, not modified source rigs, meshes or animations.
- Export to `user://alignment_profile_export.json`, export via a user-selected native JSON Save File dialog on Android (where supported) and Windows, Android share-sheet `ACTION_SEND` of JSON **text** (not a file attachment), or clipboard. Import from native JSON Open File dialog or paste/clipboard. Android SAF file-picker behavior is not physically verified and clipboard/share is the fallback.
- Import performs format/schema/size/type validation, SHA-256 integrity checks, and explicit per-section approval in a confirmation dialog. Only known alignment file paths can be written. Before any replacement, the existing files are backed up to a unique timestamped `user://alignment_backups/import_...` directory. Failed writes attempt automatic restoration.
- An imported profile affects only the current device's local alignment files. Reopen creator/fitting room to refresh changes. A developer must review a user-supplied profile before promoting its fitting values into release defaults on both platforms.
- Character hero, inventory, quest, progress, skeletons, rigs, original bone maps, GLB/FBX assets, animation tracks and original texture resolutions are deliberately excluded. No game-generated asset replacements or compression.

## Verification
Local Godot 4.5.1 tests used isolated APPDATA/LOCALAPPDATA folders, never the live user's local saves. `ALIGNMENT_TRANSFER_V268_OK`: four-section exact-byte export/import round-trip, schema/tamper rejection, fake section rejection, partial-import preservation, unique backups, native file-save callback, file-open callback, UI controls. `ALIGNMENT_TRANSFER_LAYOUT_V268_OK`: small landscape and desktop logical canvas bounds; distinguishes physical device pixels from stretched Godot logical coordinates. `ALIGNMENT_EXISTING_SAVE_READ_OK`: tested validated export against read-only copies of four real development fitting files. Legacy `unified_menu_v244_smoke.gd`, `touch_scroll_universal_v267_smoke.gd`, `fitting_presets_ui_v224_smoke.gd` and `character_runtime_v256_smoke.gd` all pass.
CI adds strict PC/mobile-simulation import/export and responsive-layout test gates.

## Remaining device gates
The Android native Open/Save picker, sharing text Intent, Android clipboard paste and physical touch interaction still require on-phone validation. Godot 4.5 native FileDialog depends on Android's system provider and SAF behavior; fallback JSON text copy/share/import is available. Production Android/Windows export, signatures, update manifests, download assets and installed device behavior are not verified by local Godot tests. No automatic cloud or direct phone-to-Stormfather transport is implemented.

## Version
v0.3.268, Android versionCode 289. This update is scripts/UI/tests/docs only; existing signed identity and original content-pack references remain unchanged.
