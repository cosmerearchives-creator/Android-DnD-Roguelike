# Forests of Hell — v0.3.213 PSD creator and reusable typography

The user's original 1920 x 1254 Appearance Body Screen.psd is the visual source of truth. Its 55 editable layers remain byte-identical at assets-source/ui (SHA256 1a7d8305d4f6051645d3e05729361a348a4d21ce8381bc58a844dd30f7f5c3b2). Source parser scripts/extract_creator_psd_v213.py recreates 22 original-sized lossless RGBA panel, button, slider and icon files and two alpha-trimmed derivatives.

The Body screen recreates the original PSD frames, symbols and 3 slider rows nearly 1:1 in existing Godot creator coordinates. The right panel is at x972 and its expanded model preview x421..966; Body height 54..84in, Frame 0.5..1.6 and Weight 90..260lb remain real interactive Godot HSliders updating the original appearance values. Male/Female symbols change existing gender display preference only because the user has supplied a compatible female skeleton, not a male replacement. Non-Body appearance pages reuse the new panel art and decorative typography while keeping all original hair/ear adjustment controls and saves.

New theme module godot/creator_ui/creator_fantasy_theme.gd uses SIL-OFL Cinzel Decorative for ornamental headings and MedievalSharp for buttons/readouts, dark engraved shadow, aged-gold color and a procedural canvas glyph patina shader. Text remains dynamically editable/scalable. The fonts' licenses are included. This is the reusable foundation for a later independently approved game-wide UI redesign, not an unsolicited modification of inventory/pause/HUD.

User saved character data remains intact; the screenshot captured with neutral skin uses only temporary in-memory settings and restores the original bright red saved skin afterward. The model, 66 original bones, rig mappings and all normal/base/roughness textures are unchanged. Source PSD import shows compress/mode=0 and size_limit=0, preserving native resolution.

Godot 4.5.1: all 17 headless regressions pass, with 5 known pre-existing dummy-renderer cleanup errors. GTX1080Ti/OpenGL screenshots of Body and Hair were inspected at 1673x940. Physical Android and published release verification remain separate gates.
