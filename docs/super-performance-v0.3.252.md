# v0.3.252 — Super Performance (Android-only)

New optional phone graphics preset, selected in Main Menu > Settings & Updates. Preserves Performance, Balanced and Quality with their exact existing parameters. Super Performance is explicitly opt-in (existing default remains Performance) and takes effect the next time forest loads.

- 3D framebuffer scale 0.50, HUD stays full-res; camera far 23m; scenery visibility 12m; vegetation density 0.14; corpse display limit 2; enemy visuals 13m; 30 FPS cap.
- All authored source scenes, textures, meshes, bone maps, animations, scenery placements, enemy AI, D&D attack rules and spawn counts remain unchanged. No asset quality degradation or precomputation.
- Nearby noncombat hostile animation trees are manually advanced at ~12Hz rather than continuously. Active melee attack animations are kept at their original evaluation rate; full-rate combat and physics remain. Distant hidden enemies still have animation trees disabled and 4-frame accumulated AI scheduling from v0.3.251.
- Platform-limited using PHONE_QUALITY.is_phone and mobile_enemy_anim_fps only in the new preset. PC graphics unchanged.
- Godot 4.5.1 headless regression passes: super_performance_v252_smoke, phone_quality_v238_smoke, mobile_cpu_budget_v251_smoke, android_mobile_performance_v236_smoke and chunk_streaming_v244_smoke. Headless tests cannot prove real Android frame rate, animation smoothness, graphics memory/temperature, or actual release installation.
- Local user changes in front_menu.tscn and project.godot remain unstaged. No user-provided sources modified.
