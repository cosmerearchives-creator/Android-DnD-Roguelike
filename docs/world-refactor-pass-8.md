# World refactor pass 8 — general and racial abilities

world.gd: 3,894 -> 3631 lines (263 fewer; initial 5,038). New world_abilities_controller.gd owns general/racial menu construction and population, availability, dispatch, fighter/War Priest checks, nearby sleeper lookup, Warding Flare, Lay on Hands, Healing Hands, Divine Sense and Magical Tinkering. It owns the shared popup/list, sense timer/markers and tinkered item keys. Existing world compatibility accessors/setters and delegates preserve callers, shared UI use by spells/reactions, tick ordering and save formats. Popup creation retains its original startup position.

All 15 extracted method bodies match the pre-pass source after only world reference qualification and dynamic local inference normalization; see local body-equivalence.txt. Popup construction is moved verbatim. Shifter-specific actions, spell resolution, common combat state and rule libraries remain in their existing owners. No new abilities or rules.

## Validation

- Godot 4.5.1 editor import passed. Existing Android build-tools directory warning remains; this was a PC build.
- Focused actual hub test passed headless and NVIDIA OpenGL: ABILITIES_REFACTOR_RESULT failures=[]. Exercises real menu button callback healing, pool depletion, unavailable-action rejection without resource spending, racial single-use heal, poison neutralization (GPU fixture), Divine Sense use/duration/marker expiry, racial menu rebuilding, Second Wind bonus action and bounded healing, Dash action, tinkering light toggling/shared lighting and persisted item keys/single state owner. It does not exhaustively retest every dispatch branch or reaction.
- Existing continuation integration passed: targeting/input/confirm/cancel, action resources and preferences, VFX, fitting, portal walking and grass quality; CONTINUATION_RESULT failures=[].
- Full packaged menu -> creator -> hub -> inventory -> eight normal dummy attacks -> menu -> saved hub passed for Shifter, exit 0. RESTORED_GAMEPLAY_PASS shifter and shutdown-ready markers confirmed. Gnome was tested in pass 7; not repeated here.
- git diff --check on world.gd passed. Initial focused fixture called an obsolete inventory add API; corrected the test to use add_item, then reran successfully. No production change was needed for that fixture error.

## Delivery and limits

Full local package: World Refactor Pass 8; standard Play Forests of Hell.cmd updated after package verification. Existing playtest profile and prior packages retained. PCK 648025328 bytes, SHA256 24D665A1B369EB26DD4DE0229237C2614BFB0A6C43F65E4759E67029F2B51EE5. Compatible previous EXE reused unchanged; Windows export templates remain unavailable.

Inherited shutdown ObjectDB/RID/texture/font warnings and missing compatible test-cleric casting clip remain. Physical Android and exhaustive manual visual acceptance unverified. No commit/push/release/version change; main HEAD d20db71, version 0.3.280/build301. Extensive pre-existing local changes preserved.

Next focused candidate: predefined-origin/Shifter action and stance handling. Inspect current ownership and callers before extracting; preserve original assets and combat behavior.
