# Local continuation verification — 2026-12-07

Local-only update on main, unchanged HEAD d20db71a72ac94a1a4c1128c8f8063238541c8e8, version 0.3.280 / build 301. No commit, push, tag, version bump, remote write or publication. Existing dirty/untracked work was preserved.

## Implemented

- Q tap cycles living visible on-screen targets, with in-range candidates first and stable instance ordering within each range tier. Q held for 350 ms releases the lock. A red ground ring follows the locked target. Invalid/dead targets move to a valid candidate or clear the lock. Focus loss clears pending Q state.
- Tab holds QT targeting with captured mouse aiming, central reticle and target/area previews. Release confirms; Escape, focus loss or invalid confirmation cancels without spending combat resources. Camera transform and projection restore on completion. Existing Instant/Hold/Tactical paths remain connected. Ground targeting raycasts ignore creature bodies while respecting environmental collision.
- Existing lightweight spell meshes now cover all 42 LIVE spell entries through the shared cast, area, missile, Bane, Command, Shield and sustained Witch Bolt paths. Damage-type colors and existing spell artwork identify impacts. Projectile impacts begin after travel and persist 0.5 seconds; utility/self/area effects have a matching brief marker. Parent nodes now free themselves, fixing the prior accumulating empty-effect nodes. Sacred Flame retains its existing dedicated effect. Unsupported catalog entries remain disabled; this change does not implement missing spell rules.
- Portal dirt foundation uses the existing full-resolution dirt texture on an irregular footprint. Static collision is baked from the supplied portal geometry including all three stair treads, independently of ON/OFF visibility. Portal-local step-up handles the existing approximately 0.28 m risers. Source portal models/materials are unchanged. Existing state toggling and solid gateway behavior remain; there was no teleport interaction in the preceding source.
- Seamless forest terrain returns to continuous plane batches. Separate short 3D grass blades use deterministic chunk MultiMeshes and one shared material, capped at 25 desktop batches. One new chunk builds per frame. All five phone density/distance presets apply. Player proximity flattens grass smoothly; hub paths, portal and important NPC work areas are clear. Arena foliage is bounded to its actual floor. No original texture, character mesh or rig was altered.
- HUD retains its selected texture between draw frames, fixing the white-square icon. Universal actions keep gold artwork; spell and special staff artwork remains distinct. Inventory Actions and gameplay preferences now synchronize immediately, preventing assignment/mode changes from being overwritten by stale gameplay state.
- Weapon Fitting includes Minotaur Blacksmith with its existing model, original 28-bone rig, materials, Heavy Hammer Swing, Running and Walking clips, and original maul. Shared maul attachment code applies saved per-clip transforms/hand choice in both fitting and the hub smith. Finger sliders are disabled for this original rig, which has no finger joints. The fitting viewport owns its 3D world so other scene geometry cannot enter the preview.

## Controls

| Input | Result |
| --- | --- |
| Tap Q | Cycle target lock |
| Hold Q >= 350 ms | Unlock |
| Hold Tab + move mouse | QT aim and preview |
| Release Tab | Confirm valid target/ground |
| Escape during targeting | Cancel, restore camera, spend nothing |
| 0–9 / numpad 0–9 with Num Lock on | Select assigned action; does not cast by itself |
| I, then Actions; hover an action and press a digit | Assign that shortcut for this character |
| Left click | Execute selected action using Instant/Hold/Tactical preference |
| C / Shift+C | Existing Hide / independent crouch |
| WASD, Shift, Space, V, E, F, Escape outside targeting | Existing movement, run, jump, camera, loot, automatic-attack toggle and pause |

Fresh Testing Branch preferences default 1 to Weapon Attack and 2 to Sacred Flame. Existing character bindings are preserved.

## Validation results

- Godot 4.5.1 final headless editor/import completed exit 0, with no parse or missing-resource errors (final-import.log).
- Existing testing_branch_actions_integration_local test passed Instant/Hold/Tactical action/mana checks (actions.log).
- New continuation_validation.tscn passed headless and NVIDIA GTX 1080 Ti graphics checks. Final graphics marker CONTINUATION_RESULT failures=[] (final-gpu.log). Covers multi-enemy cycling, range priority, dead-target replacement, Q hold release, QT mouse/cancel/confirm, perspective/orthographic restoration, invalid-target resource preservation, all 20 digit/numpad selections, persisted assignment and actual Actions-panel reassignment, 41 shared VFX variants plus Sacred Flame combat resolution, effect lifetime/cleanup, Minotaur original bones/clips/maul and saved hand, portal states/tread collision/walking, foliage streaming and all five phone density presets.
- Portal tread raycasts at hub offset Y=5 returned 5.2808, 5.5502 and 5.8208 m. Walking ended at Y=5.8245 on the upper landing, without jumping.
- Actual G:/ChatGPT Projects/Forests of Hell/Launch Testing Branch Room.cmd was run. It now specifies res://testing_branch_room.tscn instead of opening the front menu. Native Windows input verified Q lock/red ring, row 1/2 selection, correct gold/spell icons, and numpad 2 with Num Lock enabled. Original Num Lock state was restored after testing. Held input/camera edge cases were verified by engine input-event tests.
- Exported full local PCK passed menu -> character creator -> hub -> inventory -> dummy attacks -> menu -> saved hub checks, both headless and NVIDIA graphics. Eight normal dummy attack hits verified. Logs package-gameplay2.log and package-gpu2.log contain RESTORED_GAMEPLAY_PASS and shutdown-ready markers; exit 0. The older fixture was updated to follow the current informational Cantrips/Spells/Features pages and wait for asynchronous GPU scene loading.
- Inspected GPU captures lock-and-spell-hud.png, minotaur-fitting.png, portal-stairs.png and full-hub.png. The packaged full-hub capture verifies visible ground-level foliage, dirt foundation and clear player/NPC feet.

## Remaining issues / unverified

- The older sacred_flame_combat_integration_local test still fails at its legacy Cast_RangedWeakOneHanded_01_Standard animation prerequisite. Current testing-room avatar uses the original Shifter rig/animations and does not contain that clip. Gameplay casting, save/damage resolution and VFX pass the newer integration checks. No unrelated rig or fabricated casting clip was substituted. A compatible supplied casting animation is still needed for this avatar if it is to remain the testing cleric.
- Existing Godot shutdown ObjectDB/RID/resource leak warnings remain in world/inventory integration runs, including the packaged run. These are distinct from the fixed per-cast VFX parent leak. Full-session memory/performance profiling remains outstanding.
- Physical Android installation, FPS/thermal testing and exhaustive manual in-combat review of every spell were not performed. Phone setting behavior was simulated and validated in engine tests. Existing mobile texture snapshots/export substitution were left unchanged.
- Minotaur fine weapon alignment through every frame and Gnome extreme finger curls remain user visual-review items. No new hand/finger skeletons or arm IK were added in this continuation.

## Local build

Full game launcher: C:/Users/thebl/Documents/ChatGPT/Android DnD Roguelike/Forests of Hell - Full Local PC Build/Play Forests of Hell.cmd

The launcher now selects Local Continuation Update and preserves Playtest Profile. Earlier packages remain available. A new PCK is paired with the unchanged existing compatible Windows executable.

PCK: 647996660 bytes; SHA256 C221ADD4C0842A9AF75E77908F973C3AD44FE765A246672C503452D4277615FF.
EXE SHA256: 3BBA9F68131498157E02EC44C296F996DD0A4D64C8FDB582D2794BD59FEB4465.

## Files changed in this continuation

Existing runtime scripts: godot/world.gd, combat_targeting_overlay.gd, combat_action_preferences.gd, combat_actions_panel.gd, hud.gd, cantrip_cast_vfx.gd, hub_v1.gd, origin_weapon_fitting.gd.

New runtime scripts: godot/streamed_foliage.gd, foliage_clearance.gdshader, minotaur_maul_equipment.gd. New regression scene/script: godot/tests/continuation_validation.tscn and .gd. Two local launcher targets updated. Documentation appended to HANDOFF, IMPLEMENTATION_STATUS, CHANGELOG, TEST_CHECKLIST, MASTER_DEVELOPMENT_PLAN, DESIGN_DECISIONS and KNOWN_ISSUES; this report is docs/local-continuation-2026-12-07.md.

Evidence and before-edit copies: C:/Users/thebl/Documents/ChatGPT/Android DnD Roguelike/Local Development QA/Continuation. session-changes.patch compares this session against those copies, rather than mixing in earlier uncommitted changes.
