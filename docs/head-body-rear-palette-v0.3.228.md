# Forests of Hell v0.3.228 — Goblin head matches the back of the original female body

**Source of truth**: the original user-supplied, unchanged 66-bone female model `godot/assets/female_no_race_base.glb`, specifically the UV-mapped skin on the back of the torso and shoulders. The color target is not sampled from a screenshot, arbitrary reference shade, or another model.

## The color mismatch

The female body source has a peach-pigmented baked base-color atlas while the supplied goblin head has an olive-green baked base-color atlas. Simply assigning both materials the same Godot `skin_color` multiplier preserves the mismatch because their underlying albedo differs.

## Derivation and preservation

- Script: `scripts/derive_goblin_head_body_palette_v228.py` (offline Pillow/LittleCMS processing).
- Body source: `godot/assets/female_no_race_base.glb` with original vertex, normal and UV arrays; sample actual rear-facing skin surface vertices (normals pointing toward negative Z, torso height Y 0.65–1.40m, center X +/-0.18m), excluding clothing/dark pixels.
- Reference skin was measured from **2,597 rear-body samples**, median RGB **(240, 159, 114)**.
- Original goblin head skin was sampled from **1,723 UV-mapped olive skin surface vertices**, median RGB **(146, 128, 62)**.
- Convert both sample medians to CIE LAB. Shift head skin luminance and chroma by **(+48, +27, -2)** in Pillow/LittleCMS 8-bit LAB. Apply the transformed head pixel image only through a softly feathered HSV skin mask. Existing facial shading, sculpt texture details, normal texture, metallic/roughness maps, eye regions, lip and inner-ear color retain their own detail and material behavior.
- Output: `godot/assets/appearance/heads/female_goblin_head_body_matched_basecolor.png`, **2048×2048**, **4,585,712 bytes** as originally generated, SHA-256 `ae88500f7694761b9b8657f8cae14e7368d83f0ebbf9bea9e00b502106b40602`.
- All source PNGs, GLBs and skin UVs remain unchanged. The derived albedo has an explicit lossless Godot import (`compress/mode=0`, `detect_3d/compress_to=0`, no image-size cap).
- `godot/character_appearance.gd` now creates a per-instance duplicate of the imported head PBR material and substitutes only its **base-color texture** with the derived image. Keeps the original imported normal/metallic/roughness map references identical. The ordinary skin-color selector multiplies the new peach baseline exactly as it does the base body.
- Works only when `Female Goblin (Test)` is selected. `Original` still fully restores original body/head mesh and ears. Original 66-bone female/82-bone male rigs, their animations, finger bones and bone maps unchanged.

## Quality checks

- Godot 4.5.1 `res://tests/head_body_palette_v228_smoke.gd`: confirms 2048x2048 matched texture is selected only on the optional head, normal/metallic/roughness source texture references unchanged, tint remains functional, fallback original restored, full original female/male bone counts intact. Marker `HEAD_BODY_PALETTE_V228_OK`.
- Real GTX1080Ti creator GPU captures: `Workflow Pipeline QA/v228_head_front.png`, `v228_head_back.png`, `v228_head_side.png`, `v228_original_head_front.png`. Visually compared back of head with original shoulders and upper back.
- Remaining limitation: head and body have different original geometry, and their neck seam is still visible. This corrects baked pigmentation, **not the neck mesh junction, skin weights or facial expressions**. Source skin-color spots/shadows on eyes, nose and mouth intentionally remain rather than flatten the face into a single color.
- Earlier Godot renderer `Parameter "material" is null` warnings on repeated creator refresh are still reproducible on the Original head and are not introduced as part of this texture edit.
- Include the new strict marker in GitHub Actions v0.3.228; actual APK/Windows release and updater verification remain separate.
