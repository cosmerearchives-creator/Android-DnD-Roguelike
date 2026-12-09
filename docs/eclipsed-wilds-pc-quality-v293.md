# v0.3.293 — Eclipsed Wilds: Full desktop-quality graphics on Android

**Authorized:** December 9, 2026. The user is testing on a phone but explicitly wants the experimental procedural world developed **as if for PC**, preferring an ambitious visual quality pass and later selective rollbacks rather than cautious incremental graphics changes.

## Scope and rendering policy

Eclipsed Wilds remains a distinct 2,048 × 2,048 m portal destination, not the existing hub/forest. Both Android and Windows now use the **same high-quality generated meshes, high-density forest/grass, mountain relief, shadowed directional lighting, cloud sky and long-range camera**. Mobile-specific low-poly tree, density, terrain and fog branches were removed. Mobile **only retains a smaller bounded resident detail-chunk radius** (7×7 versus PC 9×9), not different mesh or material quality; far-field geometry fills beyond the resident detail radius. Previous independently saved 3D grass on/off toggle remains respected even in Ultra Performance.

## Graphics created without imported environment models

- Detailed branching *actual 3D tree meshes* generated from code: tapered bark cylinders, organic pine bough whorls, thousands of needle-like leaves, broadleaf branch networks with hundreds of individually shaped two-sided leaves. Five deciduous and pine appearances; materials use procedural bark striations and moving colored foliage instead of cone/blob placeholder models.
- Terrain 1.6m sample spacing near the player and 2.5m further away, on both phone and PC. Deterministic erosion and large distant ridgelines rise up to 140m while the portal landing stays flat. A shared 160×160-cell, 2km-diameter relief mesh supplies continuous distant mountains without far-chunk allocations, drawn below higher-resolution walkable streamed geometry.
- Shader-generated forest soil with fBm biomes, moss, gravel, weathered rock, fallen leaves, and the winding earth path. Existing user asset textures and models are **not changed or downsampled**. Jagged stone boulders replace smooth default spheres.
- Dense GPU-instanced ground foliage on *both* platforms: **12,000 grass candidates, 260 ferns, 540 wildflowers, 125 rock candidates and 92 tree candidates per 64m chunk** before location/slope/water exclusions. Three-dimensional florals are separately rendered with bright, wind-animated petals; 3D ground cover still honors the saved toggle.
- Animated river follows the generated riverbed and has foam, crossing ripples and color variation; curved waterway uses 512 segments. Gradient sky now includes locally generated 512×256 fractal cloud texture; atmospheric distance fog, warm directional sun and real shadows use the desktop values on Android.
- Enhanced procedural ruins with engraved stonework, gilt inlays, broken rubble, crystals and controlled point lights, plus **three entirely new distant destinations:** Stormglass Watchtower, Ancient Highland Citadel, Veiled Silver Falls. Existing return gateway, arch, observatory, Thornspire and sanctuary remain. The **Tour Landmarks** control now cycles through the new destinations too.
- All new environment graphics are local Godot-built geometry, shader noise or a temporary procedural image. No new GLB imports, no externally downloaded textures, no changes to supplied player rigs or story cinematics.

## Memory, limits and verification

The user's choice to exceed comfortable phone settings is deliberate. On Android, gameplay uses the desktop mesh/material fidelity, a **620m camera far plane** and 7×7 region-streaming cap, plus low-cost 2km relief. On PC it uses 9×9 detail sectors. Actual mobile GPU memory, FPS, thermal conditions, and app survivability under fully populated sectors must be verified on real hardware. A prior physical low-memory Android kill is documented elsewhere; neither headless process allocation nor GPU testing on Stormfather proves mobile safety. If it struggles, first disable 3D Grass; do not silently degrade existing art.

New local Godot test `tests/mobile_desktop_visuals_v293_smoke_cli.gd` checks the Android simulated scene uses desktop mesh fidelity, 620m far plane, continuous mountain relief, clouds, 38,220+ needle vertices, broadleaf leaf geometry, instanced vegetation, flowers, new far landmark, and bounded residency; initial headless static allocation was **225 MiB**, not hardware Android RSS/VRAM. Updated existing mobile procedural smoke checks 49-chunk cap instead of the old sparse 25 while retaining saved grass ON/OFF regression. The existing portal roundtrip/bounty tests and whole baseline are release gates. Actual GPU rendered scenes on Stormfather's OpenGL Compatibility renderer were used to identify and remove a dense, camera-obscuring fern layer and blocky leaf-litter tiles.

The signed production APK/PC binaries and hosted manifests are considered delivered **only** when `scripts/one_take_release.py` reports `PUBLISHED_VERIFIED` and GitHub verification succeeds.
