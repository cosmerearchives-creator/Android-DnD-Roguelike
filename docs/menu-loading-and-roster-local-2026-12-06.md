# Menu-to-selector and hub loading screen, corrected roster package

Fixed the local stale-executable issue: Play Full Local Test.cmd still launched a Merchant-Farm package built before correcting John/Vaelith selector slots. The CURRENT source origin_character_select.gd retains six slots in this order: Unknown Tiefling (Paladin placeholder), Unknown Assimar (Jane's prior position unchanged), Unknown Sea Elf (Male) (Archer placeholder replacing selector Vaelith), Unknown Gnome, Unknown Shifter, and previously existing Unknown Sea Elf. Vaelith remains a separate hub NPC. All source 28-bone GLBs and animation clips preserved; new placeholders remain deliberately not playable. Added an actual persistent loading screen using existing ForestLoading autoload for New Character, Enter Hub, and Gnome/Shifter Save&Play. A displayed overlay receives two render frames BEFORE heavy scene construction, then resources load on a graphical driver using ResourceLoader.load_threaded_request with progress reported, using safe synchronous path for Dummy/headless renderer. Overlay persists through destination setup, hides after the selector or world scene reports ready, handles failures without abandoning menus. Consistent existing black/gold minimal UI and serif HUD font. Original world controller/camera/HUD/action systems and character saves remain unchanged.

## Verification

Godot4.5.1 source parse/editor import PASS exit0. Source Gnome complete menu, creation, native hub, return to menu and saved hub reload PASS exit0. True real-GPU graphical loading test displayed loading overlay on New Character and Enter Hub and verified all 6 updated roster identities, native original world camera/HUD/player and scenery-only blacksmith hub with no second controller. Captured four real 1600x900 screenshots under G:/ChatGPT Projects/Forests of Hell/Asset Imports 2026-12-06. Actual assertions printed LOADING_FLOW_PASS; inherited Godot GLES3 resource shutdown crash returned exit -1, so package QA is still pending. No Android or sustained manual PC input test.

## Outstanding

Full package QA, Windows launcher, Android and original camera/blacksmith separate repairs.
