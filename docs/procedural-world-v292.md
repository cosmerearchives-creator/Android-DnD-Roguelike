# v0.3.292 — Eclipsed Wilds procedural graphics test realm

Approved 2026-12-08. The user requested a **much larger secondary world accessible through the existing portal**, to push the quality of scenery we can generate ourselves rather than obtaining a separate 3D model for every prop. **Desktop-first visual target, Android playable for field testing**, avoiding needless allocations. The user clarified that **3D grass must be a saved on/off toggle**, not solely dictated by graphics presets.

## Player-facing behavior

- Existing hub portal shows a destination menu when interacted with near Vaelith. **Eclipsed Wilds — 2 km Generated World** is immediately available for visual testing even without accepting a bounty. The original Goblin Bounty option remains present and only activates after the bounty board acceptance. The old bounty status, Vae dialogue flags, Essence, saved character, class, equipment and original quest reward/return workflow remain unchanged.
- Eclipsed Wilds is a **2,048 m × 2,048 m** deterministic terrain sandbox; one kilometer from its center to each edge. It uses the existing character, camera, inputs, spells, inventory HUD and health/mana resource rules.
- Procedural ruined arch, observatory, astral circle, sanctuary, return gateway and winding waterway, with an optional **Tour Landmarks** button to rapidly inspect multiple biomes. **Return to Hub** always available, plus E / Return Through Portal while near its entrance. The procedural sandbox does not spawn quest enemies or grant Essence/XP, which is intentional while testing graphics.
- The original hub and legacy forest/bounty arena are untouched except for the explicit portal destination menu and shared grass toggle.

## Original generated graphic pipeline

- `procedural_expedition_data.gd`: seeded, deterministic rolling highlands, eroded ridges, river valley, clearings, moisture/slope climate fields; terrain spans 2 km and is generated as needed, not a preallocated massive mesh or oversized image texture.
- `procedural_expedition_world.gd`: chunked 64 m terrain meshes with real trimesh **terrain collision**, nearby instanced pines/silverleaf trees, basalt outcrops, crystal clusters, fine wind grass, shader-generated surface features, translucent animated water and a dynamically lit procedural sky. No new imported scenery GLBs, UV texture maps or user-supplied rigs are required. Original user player/weapon assets continue to be used unchanged.
- `procedural_expedition_landmarks.gd`: unique ruined gateway, celestial orrery, Thornspire stone circle, magical sanctuary, entrance gate, using Godot procedural boxes, low-sided cylinders, spheres, toroids, animated rune membrane and modest desktop-only local emissive lights.
- Original shaders: `procedural_expedition_terrain.gdshader` (biome rock/moss/earth textures from world-space noise and walkable dirt trail), `procedural_expedition_stone.gdshader`, `procedural_expedition_water.gdshader`, `procedural_expedition_grass.gdshader`, `procedural_expedition_portal.gdshader`.
- Existing Compatibility renderer maintained across Windows and Android; desktop gets higher mesh tessellation, deeper detail rings, denser 3D grass and shadows. Mobile uses reduced per-chunk geometry and instancing, conservatively limited resident rings, existing preset resolution and saved draw-distance controls. No fake background service, no infinite scenery cache.

## 3D grass toggle

Main Menu → Settings → Performance → **Enable 3D Grass** (Android and PC), `grass_3d.cfg` device-local persistence; takes effect on the next world load. If never touched, Performance, Balanced and Quality mobile presets default ON, Ultra and Super default OFF, and desktop defaults ON. The saved toggle overrides **any** preset either way, including allowing Ultra ON and Quality OFF. This controls raised 3D grass blades, not the underlying textured ground, which remains visible. Applies to the legacy generated ground and the Eclipsed Wilds renderer. The preset selector updates the displayed default only when the user has not saved a manual override. Texture/source fidelity is unchanged.

## Verification evidence and limits

- `tests/procedural_expedition_v292_smoke_cli.gd` confirms independent world loads, area size, generated water and portal, terrain/collision, chunk streaming after moving, bounded PC residency and landmark-tour navigation. Headless Godot static allocation about **230 MiB** in the isolated PC sample, **not actual GPU VRAM or phone RSS**.
- `tests/mobile_procedural_expedition_v292_smoke_cli.gd` checks preset defaults and toggle, persistence, both ON and OFF following world reload, scene streaming bounds, and mobile low-memory headless process. Example simulated Android static allocation about **215 MiB**. Physical Android FPS, GPU behavior, real RAM/thermal limits remain device validation pending.
- `tests/procedural_portal_v292_smoke_cli.gd` confirms hub→experimental world→hub roundtrip without changing preexisting bounty state.
- Actual OpenGL 3.3 / Godot 4.5.1 Compatibility GPU-rendered screenshot samples on Stormfather's GeForce GTX 1080 Ti were visually inspected at spawn, Moon Arch, and Ruined Observatory. A mesh winding error (invisible terrain) was found and corrected using these captures; final images show shaded continuous terrain, trees, mixed foliage, generated path, landmarks and HUD.
- Long-distance terrain is chunk streamed, not all 2 km rendered at once. Very high PC draw distances, low-end mobile framerate with 3D grass toggled ON, and rapid landmark jumping need physical Android stress testing. Eclipsed Wilds is a visual exploration test, **not a complete second quest map**.
- Real hub/forest, saved inventory, rules, character source assets, animations and Android production signing identity preserved. Do not substitute a generated skeleton for any user-supplied character, and do not downscale existing source textures.

Release verification, signed Android/Windows artifacts and exact hosted URLs are authoritative only after the persistent `scripts/one_take_release.py` workflow reaches **PUBLISHED_VERIFIED**.
