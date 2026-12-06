# Unknown Assimar and livestock farm / merchant house

Unknown Assimar replaces Jane at selector index one, using the original supplied Aasimar 28-bone GLB. The selected origin is intentionally placeholder only: no class, scores, background, starting gear or lore. Its Preview Sword Slash action plays a single loop-free copy of the user's original Right_Hand_Sword_Slash clip without altering that source animation. Only the Aasimar-specific preview camera yaw was adjusted to avoid occluding neighboring figures; no actor or bench was moved. Merchant house is west of the hub at (-29,0,-7), normalized from the original FBX to 6.6m maximum span with its original 2048px albedo, normal, metallic and roughness maps all preserved. Three dairy cows occupy a southwest pasture centered (-8,0,29), use the original 33-bone source model and three different original looping idle clips, and are enclosed by 38 existing-style repeatable fence segments with four collision walls. The original hay wagon is beside the enclosure at (-8,0,38.8). No farmer AI, crop mechanics, shop interaction or new gameplay controller was created. Godot mesh compression and automatic LODs are disabled; original image resolutions and lossless imports are preserved.

## Assets

Original uploaded GLBs/ZIP preserved byte-identically in assets-source/hub_merchant_cattle_2026_12_06. Aasimar original aba199e5f73ad8e025d9651903f3116b426e0f42827fe64efb41ed059175260a (28 bones, 5 original clips, 3 PNG maps at 2048). Cow original 69301761febb7b22cc484b993c0931cf8e62b19c7387c5b960be131687fa6151 (33 bones, 7 clips, 8192px albedo and 4096px normal/ORM). Hay wagon original b19d2f2a768883016ba4d7d6027be21ca01533433930dd718fe780aeaa6d6b25 (3 embedded 4096px PNG maps, no rig). Merchant ZIP original 5e4153f8fd85853356c4d34e22e02e812f2a25a228cfbdd4588a9434ab2adeb5 (source FBX plus four 2048px PBR PNG maps). Blender merchant full-PBR GLB 12f6f4d930817ca32eab0f75d91f7a8b199a9cdda30df80d79fef764fdfdec2f (4630 original vertices, uniform conversion scale 1.49043), full 2048px albedo/metallic/roughness/normal maps. All 28/33 source bones, bone names, hierarchy, rests, animation clips and original textures retained, no downscaling.

## Tests

SOURCE TESTED (Godot 4.5.1): integration test aasimar_merchant_cows_integration_local.gd passes exit0: Aasimar all 28 bones and five clips, original one-handed slash; merchant PBR channels present; three cow source rigs all 33 bones/all seven clips and three idle loops; 38 fence sections/four collisions, hay wagon and original gameplay-only hub. Full Gnome and Shifter native-gameplay end-to-end menu/character creation/hub/save/reload regressions both pass exit0. Real GL 1920x1080 screenshots captured for the Aasimar selector, sword slash, merchant house and cow farm. Inherited Godot headless/GLES3 resource cleanup warnings remain; Android and manual gameplay not yet verified.

## Pending

Unknown Assimar is selectable preview only, NOT playable yet: class/stats/background and a physical sword prop were deliberately not fabricated. Livestock is static idle (no walking AI), the pen is closed without a gate, and the merchant building currently has exterior-only collision with no sales UI. The original 8192px cow texture may use substantial Android memory; texture reduction is NOT authorized. Android and prolonged manual PC interactive QA are pending.

## Provenance

{
  "Aasimar": {
    "file": "G:\\ChatGPT Projects\\Forests of Hell\\ForestsOfHellSource\\assets-source\\hub_merchant_cattle_2026_12_06\\Meshy_AI_model_20261206_animate.glb",
    "size_bytes": 13794168,
    "sha256": "aba199e5f73ad8e025d9651903f3116b426e0f42827fe64efb41ed059175260a"
  },
  "Cow": {
    "file": "G:\\ChatGPT Projects\\Forests of Hell\\ForestsOfHellSource\\assets-source\\hub_merchant_cattle_2026_12_06\\Meshy_AI_Brown_Dairy_Cow_20261206_animate.glb",
    "size_bytes": 74243856,
    "sha256": "69301761febb7b22cc484b993c0931cf8e62b19c7387c5b960be131687fa6151"
  },
  "Hay wagon": {
    "file": "G:\\ChatGPT Projects\\Forests of Hell\\ForestsOfHellSource\\assets-source\\hub_merchant_cattle_2026_12_06\\Meshy_AI_Hay_Wagon_20261206_texture_remesh_quad.glb",
    "size_bytes": 43896356,
    "sha256": "b19d2f2a768883016ba4d7d6027be21ca01533433930dd718fe780aeaa6d6b25"
  },
  "Merchant ZIP": {
    "file": "G:\\ChatGPT Projects\\Forests of Hell\\ForestsOfHellSource\\assets-source\\hub_merchant_cattle_2026_12_06\\Meshy_AI_Merchant_s_Hearth_20261206_texture.zip",
    "size_bytes": 13892530,
    "sha256": "5e4153f8fd85853356c4d34e22e02e812f2a25a228cfbdd4588a9434ab2adeb5"
  }
}

No GitHub publication or version increment.
