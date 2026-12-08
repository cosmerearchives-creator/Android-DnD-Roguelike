# Forests of Hell v0.3.285 — Story introduction and portal lifecycle

Source of authority: native Google Doc “Forests of Hell Repository”, NEXT UPDATE queue, STORY-01 through STORY-07. This release does not implement unrelated historical proposals. Version 0.3.285 / Android build code 306.

## STORY-01 — Opening cinematic
- New Character opens one-time cinematic on a black screen. Reuses Vae's existing human-form hub GLB, preserved idle retarget, illuminated from darkness with a light fade and zoom toward her head.
- Displays all ten approved opening dialogue lines verbatim; transitions directly to the existing character-selection scene. The completed intro flag is persisted and does not replay for future character creation.

## STORY-02 — Consciousness transfer
- Opening dialogue explicitly establishes control of one adventurer by an independent consciousness, inability to directly read lost memories, and later character switching as consciousness transfer.
- Existing six-character selection and immediate playable hub controls remain unchanged; no unapproved new transfer mechanics.

## STORY-03/04 — Vae hub dialogue
- Before the first quest, a player near Vae can interact for the exact three-line rune-board guidance, including “Try touching one of them.”
- After first activation, a subsequent Vae conversation uses one of the two approved lines depending on prior guidance. Opening cinematic does not count as speaking with Vae. The branch runs at most once, and repeat dialogue is not invented.

## STORY-05/06 — One-time quest success/death scenes
- First success and first quest death each show their own approved Vae cinematic before returning to the hub. Each is independently tracked and persisted so it cannot replay.
- For quest deaths, the portal retrieves the body and restores its prior persisted state; the incompatible 28-bone rig is not forced through the existing finger-heavy death animation. No new death motion is fabricated.

## STORY-07 — Autosaves
- Autosave combat, rest resources, world time and bounty state on portal entry and after return. Copy combat and rest snapshots before leaving the hub.
- Quest death restores original combat/rest files and explicitly reconciles current HP in the hub before writing the return checkpoint, without modifying inventory, Essence, or user-defined interrupted-run recovery behavior.

## User-requested additional change — Mobile zoom
- Add + and − buttons at upper-left of landscape controls; adjusts mobile orthographic camera size in 1.5 increments (6–24), updates camera immediately and uses existing saved camera preferences. Does not interfere with the joystick or tactical controls.

## Validation
- story_v285_preflight_cli.gd: exact opening/guidance/portal dialogue and mobile camera zoom/return, initial hub access.
- story_v285_portal_smoke_cli.gd: first successful quest cinematic and return, first death cinematic, pre-run HP restoration, both branches, persistent flags and autosave snapshots.
- mobile_v284_ui_smoke_cli.gd (extended): all mobile buttons, including Zoom In/Out, dispatch.
- Updated existing goblin_bounty_flow.gd regression to acknowledge approved first-success cinematic and resume its original portal assertions.
- Existing full gameplay baseline and GitHub Actions remain mandatory gates.
- Pending until verified: signed Android APK and Windows downloadable ZIP release, latest update manifest, physical touch-device and visual acceptance.
