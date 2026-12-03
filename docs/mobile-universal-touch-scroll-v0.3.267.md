# v0.3.267 — Universal Android touch scrolling

## Scope / approved request

Android touch navigation across the existing Forests of Hell UI: reduce the need to grab tiny scrollbars individually. Applies globally through one application-level scroll policy rather than per-screen patches. Desktop mouse, mouse wheel and keyboard behavior must stay unchanged. No source models, textures, animations, bone maps or skeletons are changed.

## Implementation

- `godot/touch_scroll_ui.gd` is instantiated once by existing `DesktopFullscreen` autoload in `godot/pc_fullscreen.gd`. No project.godot changes, so unrelated existing local project settings are preserved.
- Policy only activates on actual Android/mobile OS builds. It observes `SceneTree.node_added` for every current and future `ScrollContainer` and `BaseButton` within scrollable content; no per-frame full-scene rescanning.
- Vertical scrollbars are consistently visible with dark-bronze tracks, gold grabbers, 44-pixel wide primary touch area and 32-pixel compact areas for narrow menus. Horizontal style strips use a 22-pixel bar, avoiding clipping their 105-pixel tiles inside 128-pixel rows.
- Native Godot 4.5 touch-drag scrolling uses an 8-pixel gesture deadzone. Buttons inside a scrollable ancestor use MOUSE_FILTER_PASS so swipe events reach the native ScrollContainer while preserving tap activation. Sliders and text input retain original interaction behavior.
- Existing disabled scroll directions remain disabled; scrollbar styling and mouse input on PC are not modified. App-supplied PSD-themed scrollbars are re-styled only when mobile policy activates.

## Local testing

Godot 4.5.1, isolated APPDATA/LOCALAPPDATA, no user save changes. Verified `TOUCH_SCROLL_UNIVERSAL_V267_OK`, `TOUCH_SCROLL_CREATOR_V267_OK`, and `TOUCH_SCROLL_MENU_INVENTORY_V267_OK`. Assertions check dynamically added content, mobile button event propagation, scrollbar styles and dimensions, vertical/horizontal scroll modes, real creator Race/Appearance/Hair/Heads panels, main menu, inventory and tab-switched item lists. Existing `inventory_tabs_smoke.gd`, `unified_menu_v244_smoke.gd` and `character_runtime_v256_smoke.gd` passed in isolated profile. CI adds three new strict tests.

Important limitation: headless Windows cannot validate actual hardware finger-drag, touch inertia, scroll-gesture cancellation on a pressed button, or Android visual hitboxes; those remain mandatory physical Android playtest checks. Synthetic touch events in headless did not move the scroll (logged `TOUCH_SCROLL_PHYSICAL_GESTURE_PENDING`); this is NOT claimed as a passed physical swipe test.

Pre-existing source/asset-related limitation: `creator_platform_v259_smoke.gd` failed locally in a fresh isolated Windows profile on standing-plane and large-race auto-framing criteria. No platform, camera, skeleton or source asset changes are part of v0.3.267. The immediately preceding v0.3.266 production workflow run 47030680330 passed that existing platform gate with its normal content generation; the fresh isolated local Windows failure is not evidence that this Android-only scrolling change affected platform/camera behavior. Production CI retains the prior platform regression as a release gate; investigate if it fails in the standard generated-content CI environment. Old `creator_psd_theme_smoke.gd` is outdated against 9 appearance categories and 8 top tabs, with missing older slider names; it was restored untouched after an exploratory test.

## Release gates

Source candidate version `0.3.267`, Android code `288`. CI Android/Windows production signing, original content pack reuse, manifests, update detection and physical Android scroll interaction must be verified independently. Retain all old releases and preserve original assets in full quality.
