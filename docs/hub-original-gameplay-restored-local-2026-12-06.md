# Restoring the original game when entering the hub

## Issue and fix
The earlier complete test build routed character creation into standalone hub_v1.gd, replacing the expected gameplay controller and camera. Corrected native world_hub.tscn now runs world.gd and embeds the old hub solely as scenery.

## Implementation
Original gameplay restored: Main Menu and character creation now enter world_hub.tscn using original world.gd. The previous separate hub_v1.gd controller, isometric ortho camera, HUD and character pawn are not instantiated. hub_v1.tscn is environment-only, retaining 400x400 tile terrain, blacksmith house/shelter, perimeter fence, Minotaur maul/anvil and Vaelith staff. Existing native world.gd camera, PC controls, HUD, player movement, inventory, actions, clock and pause remain authoritative. Both predefined Gnome Wizard and Shifter Monk native 28-bone source GLBs/animations load without modified original rigs, maps, materials or textures. Gnome and Shifter 5GP empty inventories initialize without affecting old characters. Standalone full Windows corrected EXE+PCK is at G:\ChatGPT Projects\Forests of Hell\Hub Prototype\Restored Gameplay Test. Alias: G:\ChatGPT Projects\Forests of Hell\Play Full Local Test.cmd. No commit, push, public release or version bump.

## Acceptance
PASS: source end-to-end Gnome and Shifter menu->creation->hub->menu->saved hub exit0; packaged executable the same two full flows exit0; native HUD/camera/player/clock and source animation asserted, prototype second camera, HUD and controller absent; native screenshot 1600x900 verified PC=true projection=PERSPECTIVE and original clock/actions/HP UI; packaged GUI menu, Gnome hub and Shifter hub exit0. Existing Shifter rules/runtime, main menu, older hub geometry and asset smoke tests exit0. Remaining: physical keyboard/mouse prolonged play, Android, all equipment compatibility. Godot GL teardown sometimes prints known resource leak warnings even on exit0.

## Package
{
  "name": "Forests of Hell original world gameplay / restored blacksmith hub",
  "base_commit": "175b993",
  "public_version": "0.3.279",
  "build_number": 300,
  "published": false,
  "local_only": true,
  "launcher": "G:\\ChatGPT Projects\\Forests of Hell\\Hub Prototype\\Restored Gameplay Test\\Play Forests of Hell - Restored Gameplay.cmd",
  "shortcut": "G:\\ChatGPT Projects\\Forests of Hell\\Play Full Local Test.cmd",
  "exe": "Forests-of-Hell-Restored-Gameplay.exe",
  "exe_bytes": 96584192,
  "exe_sha256": "3BBA9F68131498157E02EC44C296F996DD0A4D64C8FDB582D2794BD59FEB4465",
  "pack": "Forests-of-Hell-Restored-Gameplay.pck",
  "pack_bytes": 3059984532,
  "pack_sha256": "E348BE6AA70CF4CD8C7ADB3D08EFDB624F47B8297EE01673E2B6A7AF1676D737",
  "runtime": "world_hub.tscn -> world.gd -> hub_v1.tscn scenery_only",
  "acceptance_source": {
    "gnome": 0,
    "shifter": 0
  },
  "acceptance_package": {
    "gnome": 0,
    "shifter": 0
  },
  "graphical": {
    "original_pc_perspective_screenshot": true,
    "menu_exit": 0,
    "gnome_hub_exit": 0,
    "shifter_hub_exit": 0
  },
  "not_tested": [
    "manual prolonged keyboard/mouse session",
    "Android hardware",
    "all future equipment fits"
  ],
  "warnings": [
    "inherited Godot GL shutdown-resource warnings after otherwise clean graphical exit"
  ]
}
