# v0.3.271 — CI audio import and compact installer repair

Date: 2026-12-03. Repository: `cosmerearchives-creator/Android-DnD-Roguelike`, `main`. Same gameplay version `0.3.271` / Android version code `292`.

## Original failed run

Production workflow `47146779139` (`Godot Android and Windows`, source commit `1f6b145efc61bb6fe673fbf652eceec09254671c`) failed job `144396843684`, step `Import and export both platforms`. Godot/Linux first import reported `Preload file "res://audio/menu_song.mp3" has no resource loaders` and likewise `adventure_song_1.mp3`, preventing `ForestLoading` autoload creation. Then `landscape_mobile_hud_v240_smoke.gd` could not compile because `ForestLoading` was unresolved and failed its 90-second CI test gate. **No APK, Windows ZIP or signed release resulted from that failed workflow.**

## Repair

- Replace compile-time `preload("res://audio/*.mp3")` in `forest_loading.gd` with on-demand `ResourceLoader.load(path) as AudioStreamMP3`, after Godot finishes importing. Cache the two original streams, reject missing/empty data, keep original loop behavior, persistent music player, mute volume and master-bus mute behavior. Original source MP3 files remain unchanged and untranscoded.
- Godot exported PCK packs imported MP3 resources as `AudioStreamMP3`. A preliminary `FileAccess.file_exists("res://audio/...")` approach failed in a test pack even though `ResourceLoader.exists()` and `ResourceLoader.load()` succeeded. That approach was **discarded** before publication. Exact original imported stream data lengths in the pack were `3,475,956` (menu) and `3,064,266` bytes (adventure).
- Include `audio/*.mp3` explicitly in the **compact Android and Windows installers**, both checked-in `godot/export_presets.cfg` and generated compact installer presets in `scripts/prepare_content_packs_v218.py`. Historical content-group selection remains unchanged; no original GLB, skeleton, bone map, PBR/texture or audio source file changes, no quality reduction and no large content-pack redownload.
- Resolve the HUD mute singleton through `get_node_or_null("/root/ForestLoading")`, avoiding the unresolved global constant in isolated HUD script compilation. When the singleton exists, mute notifications still redraw the HUD and report the real state; only absent-autoload test contexts safely default to unmuted.
- CI verifies both original audio source files exist and **executes the music playback regression against the newly exported Windows compact PCK**, failing on missing audio/resources or absent `MUSIC_V217_OK` marker.

## Local evidence

- Godot 4.5.1 `--editor --import` completed with exit code 0 and no script/autoload parse errors.
- Original music source SHA256: menu `97dce9e81997a116c1b2c98873caaa5448eb2a76e8892d0ca5a1429a880a8235`; adventure `b74679ebfed3c5f7b3e12f9c14ed5cc03187539e62de3534b940209ffc803f8b`. Existing `verify_weapons_v217.py` source guard remains.
- Isolated headless checks PASS: `LANDSCAPE_HUD_V240_OK`, `MUSIC_V217_OK`, `AUDIO_V270_OK`, `MOBILE_COMBAT_ARENA_V271_OK`, `LEATHER_PLACEHOLDER_V271_OK`, `UNIFIED_MENU_V244_OK`.
- `scripts/test_project_fingerprint_stability_v242.py`: `DISPLAY_ONLY_FINGERPRINT_V242_OK`.
- Windows compact-PCK export passed (`EXPORT_EXIT 0`), and `godot --headless --main-pack dist/ci-mp3-repair-temp.pck --script res://tests/music_v217_smoke.gd` printed `MUSIC_V217_OK`. Test was run on Stormfather with isolated Godot user data; this does **not** independently verify Android packaging, signature, physical playback or updater metadata.
- The compact test pack is a temporary local diagnostic only; it is not a published release.

## Publication status

CI fix committed to `main` without bumping `0.3.271` / `292`. New production workflow, Android APK, Windows release ZIP, updater manifests and actual phone test: **PENDING verification** until the replacement job succeeds. No completion claim should rely on this local source/PCK test alone.
