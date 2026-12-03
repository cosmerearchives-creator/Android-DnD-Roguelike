# v0.3.272 — Restore historical asset-pack reuse (no repeated head/weapon downloads)

Date: 2026-12-03. Publishing-mode hotfix to Forests of Hell / Android-DnD-Roguelike, main. Game version **0.3.272**, Android versionCode **293**.

## Failure identified with published evidence
- v0.3.269 published Android content manifest used the existing character pack from **v0.3.266** and five other packs from **v0.3.227**, with unchanged SHA-256 identities. Those were the already-cached original downloaded files.
- v0.3.271 published Android content manifest instead pointed **all six** packs to newly exported v0.3.271 PCKs. Original textures, character source GLBs, complete skeletons and bone maps, weapons, animation assets and relevant project import settings did **not** change between v0.3.269 and v0.3.271.
- Root cause: `scripts/plan_content_reuse_v221.py` included the *entire* export preset generator `scripts/prepare_content_packs_v218.py` byte-for-byte in all six source hashes. A necessary change to include original MP3s in *compact installers only* changed that script and thus invalidated every unrelated original content-pack fingerprint. The Android asset installer correctly keys downloaded PCKs by SHA-256 and so asked for all six new hashes. Simply hiding the prompt would be incorrect.

## Corrective implementation
- Pin the **byte-identical pre-regression exporter** in `scripts/content_pack_exporter_baseline_v269.py`. Validate its SHA-256 `5615ff1655f471372f1a6ba4dd8d4370f074561899eebd6db42194c3edec9335`.
- Source content fingerprints use the pinned historical generator bytes, not future compact-installer-only changes. Exact script comparison allows only the existing documented MP3 include-filter delta. Any other exporter change (which might affect actual packs) fails closed until the content-compatibility contract is reviewed.
- When the immediately preceding published release is v0.3.271, compare all original source fingerprints against the verified **v0.3.269** source fingerprints and manifests. Reuse only exact per-group matches and validate the referenced historical hosted PCK SHA-256 and byte size. Existing previously approved v0.3.241 → v0.3.239 fallback still works.
- Hard release gate for **v0.3.272** in `scripts/test_stable_content_v221.py`: compare all six Android and all six Windows manifest entries, including `id`, `release`, `file`, `url`, `sha256`, `size`, to exact v0.3.269 published manifest. **Abort CI without publishing if even one differs.** Do not silently reissue a full pack download.
- Added `scripts/test_content_fingerprint_v272.py`: verifies baseline/patched installer filters produce identical fingerprint of actual original weapon-animation assets, and unexpected generator changes are rejected; executed by release CI.
- The game runtime SHA-256 cache and required pack installer remain unchanged: if the old original SHA-named files are on the Android device and valid, they are reused with no download. Packs that are genuinely absent or corrupted still require download; the code does not bypass checksum safety.

## Verification and qualification
- Confirmed v0.3.269 and v0.3.271 published content manifests directly from GitHub releases (v0.3.270 was NOT a published stable release).
- On Stormfather, no tracked original assets or import-related `project.godot` settings changed between v0.3.269 and v0.3.271; pinned old exporter equals original from commit `7909efe`.
- PASS local `DISPLAY_ONLY_FINGERPRINT_V242_OK`; `CONTENT_FINGERPRINT_V272_OK`; Python source syntax compilation.
- Windows-local generated Godot `.import` parameters do not reproduce Linux published fingerprints; cross-platform/physical export correctness **must be established by Linux GitHub CI**. The v0.3.272 release gate is deliberately strict: if CI cannot prove 12 exact old pack identities, release publication is BLOCKED.
- No skeletons, bone maps, animations, head models, original textures, PBR maps, original songs, compression, signed APK identity, combat gameplay, or cached asset bytes are modified.
- Production GitHub Actions full Android/Windows export, signed APK/ZIP, update manifests, content-pack reuse log, and physical on-device zero-redownload outcome remain PENDING until verified. This document must not be treated as proof of publication.

## Player expectation after verified publication
Installing v0.3.272 updates the compact app only. The content installer asks for an original pack only if it is actually missing or checksum-invalid. Existing downloaded original PCKs should remain and be mounted without downloading heads, weapons, animation packs, or terrain again.
