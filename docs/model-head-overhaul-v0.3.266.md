# Model and creator overhaul

The source bodies are Female Topology Quad.glb and Male Topology Quad.glb from Body Parts/HEads. The runtime uses each supplied 28-joint skin as exported. The original playable body files and original authored animation library remain available. The equipped-weapon library adapts all 19 clips for the supplied rigs and skips only tracks targeting absent finger joints. Wrist/body motion and the weapon attachment remain in use. Finger curl on absent joints cannot be reproduced.

Both body GLBs and the 24 textured head GLBs are unchanged copies of user files. Prepared headless meshes retain the originals' vertices, UVs, skin weights, normals, tangents and material channels. Run `godot --headless --path godot --script scripts/prepare_quad_headless.gd` with the preparation script resolved to an absolute path after editor import to regenerate the two mesh resources. Race and head-family selection resolve the matching textured male/female head. Firbolg resolves the supplied Firbold head files. The switch uses the prepared mesh and the existing head attachment. The authored head texture supplies eye and lip appearance. Neck color blending was deferred.

The creator opens on Race. Class choices and proficiency categories are on the left. Proficiency options occupy two columns on the right and retain existing pick limits. The ruler uses ASCII feet/inches with the engine fallback font.

Forest entry prefetches the selected hero body, its selected head and prepared mesh when applicable, and the original weapon animation scene. On real render drivers entry resources are requested one at a time after scenery and the world scene. The load overlay retains those resources through world setup and releases the temporary references at handoff. Adapted weapon clips are reused for the same rig on repeat entries.

Local candidate checks passed for all 24 textured heads, 52 race/head/gender combinations, creator class and proficiency selection, the weapon integration, and rendered and headless simulated Android forest entry. Desktop renders were inspected for the Human neck and an equipped attack. Phone load times and the fit of every head during motion remain pending.

## Published verification

The stable GitHub release v0.3.266 targets 2991ff65258e445a2a3e5e5408fddfd91e70f773. Workflow run 47030680330 passed the Godot tests, packaging and production Android signing verification. The Android and Windows updater manifests match the published binary digests and versionCode 287. Both six-pack manifests match the published asset URLs, sizes and SHA-256 digests. The characters pack is new on each platform. The five other packs reuse their previous release URLs.
