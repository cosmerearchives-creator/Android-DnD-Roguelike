# v0.3.276 — Character creation proficiency-loop hotfix

## User-reported reproduction
Cleric / War Domain / Soldier arrives on Review with Class Skills (2/2). Create Character redirects to Proficiencies, which initially displayed the completed Class Skills choices, while Review continued saying racial training was incomplete. A screenshot showed the left category pane blank.

## Source diagnosis and changes
`creator_workshop.gd` maintained racial `skills`, `tools`, `weapons`, `languages`, ability bonus choices, class skills and background replacements under separate proficiency categories. Reentering the Proficiencies page kept a previous category or defaulted to Class Skills rather than identifying a still-missing racial category. The left menu remained a single navigation path, contributing to the inaccessible-choice report. Validation via `CHAR_PROFILE.choices_valid` remains unchanged, so the fix does not bypass D&D-required choices.

The page now selects the first incomplete category on entry and shows completion counts on the left category menu. A second OptionButton inside the main selection panel exposes every available category even when the sidebar is hidden or unreadable. The combined Githyanki skill-or-tool alternative counts as one completed requirement regardless of selected type. When a new racial skill conflicts with a previously selected class skill, the class slot is reopened instead of displaying an unreachable stale selected skill; invalid background skill replacements are likewise pruned. Finish redirects to the specific category and states where to complete it.

## Scope and tests
Only `creator_workshop.gd`, CI wiring, new `creator_proficiency_navigation_v276_smoke.gd`, version metadata and documentation change. Supplied skeletons/bone maps, model files, existing animations, source textures, materials, content pack generation and downloaded pack bytes remain untouched.

Isolated local Godot 4.5.1 smoke assertions pass: `CREATOR_PROFICIENCY_NAV_V276_PASS` (Human/Half-Elf/Dwarf navigation; Class Skills selector; mandatory language; duplicate invalidation; correct complete Half-Elf choices), `BUILD1_CLASSES_CREATOR_INVENTORY_PASS` and `CHARACTER_RULES_V256_OK`. Windows dummy headless renderer emits an unrelated null-material diagnostic after creator tests, which also occurs in the preexisting Build 1 smoke; no actual rendered PC or Android interaction test completed here.

CI PC and mobile-simulated v276 smoke added. Publication requires all CI checks, Android signed APK, Windows ZIP, updater manifest and exact cached external pack URL/SHA/size reuse. Physical Android and Windows creation of a complete level-one character and world entry remain unverified until separately tested. One early exploratory test on Stormfather invoked a race selection using the default developer Godot profile and may have saved Half-Elf appearance settings; later tests used isolated APPDATA. Verify those local appearance preferences before relying on them.

## CI smoke test follow-up
The release candidate's first Linux build stopped in `quad_avatar_creator_smoke.gd`: the new category `OptionButton` was counted as a choice button, shifting the two-column assertions and intercepting the simulated skill and tool clicks. The regression now separates the controls, opens Additional Tools through the actual picker signal, and verifies that choosing a tool replaces a previously selected Githyanki skill. No gameplay code, release version, or content packs changed in this build repair. Signed builds and updater manifests remain unverified until the replacement release run succeeds.
