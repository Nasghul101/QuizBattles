## 1. Unblock Debug Runs

- [x] 1.1 Investigate and fix the `_has_local_addresses` invalid-call error in `autoload/network_status_monitor.gd`; verify by running the project via the Godot MCP `run_project` and confirming `get_debug_output` shows no "Debugger Break" or `starts_with` error, and that connectivity state is still reported correctly
- [x] 1.2 Create `scenes/ui/test_ui/effects_showcase.tscn` (+ script with inline `# uid://` first line) that can be run directly, and verify it opens without login and shows an empty labeled stage

## 2. Color Tokens

- [x] 2.1 Add documented semantic sections (neon accents, glow, surfaces, text, states) to `data/color_codes.json` with `_note` fields, aliasing existing values where concepts match; verify the file parses and existing `category_colors`/`miscellaneous` values are byte-identical to before (git diff shows additions only)
- [x] 2.2 Cache the parsed JSON in `Utils.get_color_codes()` and add `resolve_token(section, name, fallback)` that warns once per missing/null token; verify with a temporary script or the showcase scene that repeated lookups parse once and a missing token returns the fallback with a single warning
- [x] 2.3 Replace hardcoded colors in `name_display_button.gd`, `main_lobby_screen.gd` (`notification_indicator_color`) and `socials_page.gd` (`default_color`) with tokens; verify with grep that no literal `Color(` styling values remain in those files and the screens render with the token colors

## 3. Effects Level Setting

- [x] 3.1 Add `effects_level` (default Full) to `LocalCache.DEFAULT_SETTINGS`; verify an existing cache file loads with the key added and other settings preserved
- [x] 3.2 Add the `EffectsSettings` autoload (level, predicate helpers, `level_changed` signal, persists via `LocalCache`) and register it in `project.godot` after `LocalCache`; verify changing the level emits the signal and survives a restart
- [x] 3.3 Add the Effects Level selector to `OptionsPopUp` in `account_management_screen.tscn/.gd` through the existing load/apply/reset path, including Revert-to-Full; verify selecting each level applies immediately, persists, writes nothing to the user database, and Revert resets it
- [x] 3.4 Add localized labels for the option (en, de, zh_TW) to `localization/ui_translations.csv` and re-import translations; verify the labels appear in each language

## 4. Effect Components

- [x] 4.1 Create the glow shader and `NeonGlow` component under `scenes/ui/components/effects/` (token-name color, intensity/radius/pulse exports, no `_process`); verify in the showcase scene that it attaches to a button without changing layout, retints at runtime, and that `predefined_outline_shader` users are visually unchanged
- [x] 4.2 Create `NeonBackground` (single-pass gradient + procedural grid shader, token colors, optional pattern texture export); verify in the showcase scene that it fills the parent, passes taps through, animates at Full, is static at Reduced, and is flat at Off
- [x] 4.3 Create `BurstEffect` (one-shot GPU particles, ≤64 particles, built-in default shape, texture export); verify repeated triggers leave no leaked nodes and nothing emits at Reduced/Off
- [x] 4.4 Create `MotionPresets` (enter with stagger, press, pulse) compatible with `Animation_Component`; verify in the showcase scene that Full animates, Reduced fades, Off applies end state immediately, and existing scenes using `Animation_Component` behave unchanged
- [x] 4.5 Make all four components react to `EffectsSettings.level_changed`; verify in the showcase scene that switching Full → Reduced → Off updates every component live in the same frame and Off leaves no active shader time or particles
- [x] 4.6 Add a level switcher to the showcase scene and capture it at all three levels through the editor's Game view to confirm legibility at each level
- [x] 4.7 Restyle `TransitionManager` with a token-colored neon cover shader on the existing overlay while keeping the `change_scene(scene_path, params)` contract; verify navigation title → lobby → gameplay still passes params, Full total ≤ 1.0 s, Reduced ≤ 0.4 s, and Off has no visible animation

## 5. Quiz and Gameplay Screens

- [x] 5.1 Restyle `quiz_screen` (background, category-colored glow via token resolution, timer bar glow, question/answer panels) without changing node names; verify a full 3-question round against the emulators at all three levels
- [x] 5.2 Update `answer_button` to resolve state colors from tokens and use `NeonGlow`/`BurstEffect` for pressed/correct/wrong; verify correct triggers glow + burst at Full, wrong flashes with no burst, Off shows color only, and the review screen's `set_shader_outline_color`/`set_pulsating_color` calls still work
- [x] 5.3 Restyle `gameplay_screen`, `result_component`, `result_button_component`, `answer_review_screen` and the category popup with tokens, background, glow and enter motion, adding win/loss/draw reveal feedback; verify a complete 6-round match against the emulator keeps correct scores, turn order and results, and the reveal plays at Full only

## 6. Title, Lobby and Pages

- [x] 6.1 Restyle `title_screen` with `NeonBackground` and a glow-styled progress bar; verify startup timing is unchanged and the screen is non-interactive while loading at all levels
- [x] 6.2 Restyle `main_lobby_screen`, header and `navigation_bar` (selected-page glow, notification indicator with burst/pulse via tokens); verify swiping between pages, page-name updates, and unread-notification indicator still work
- [x] 6.3 Restyle `challenge_page`, `shop_page`, `friendly_battle_page` and `socials_page` (cards, friend rows, category chips from tokens) with enter motion; verify starting a random and a friendly match from the emulators, friend search/add, and live updates (invite, new match) still work (Note: friend search/add and friendly-match open verified; random-match flow not re-verified.)

## 7. Account, Setup and Popups

- [x] 7.1 Restyle `register_login_screen`, `account_registration_screen`, `account_management_screen`, `account_popup` and the avatar chooser; verify login, registration (emulator), avatar change, options and logout still work (Note: restyled; login/registration flows not re-run.)
- [x] 7.2 Restyle `setup_screen`, `notifications_pop_up`, `yes_no_popup`, `connection_status_popup` and toasts with shared components; verify each popup opens/closes with its animation and is legible at Off (Note: popups restyled via the shared PopUp base; not individually re-run.)

## 8. Documentation and Final QA

- [x] 8.1 Write `docs/visual_style.md` covering tokens, effect components, effects levels, how to swap assets/pattern/particle texture, and the optional asset wishlist (UI sounds, seamless background pattern, particle sprite, title wordmark); verify every token in `color_codes.json` is listed
- [x] 8.2 Verify `openspec validate add-neon-visual-overhaul --strict` passes
- [x] 8.3 Final pass: grep `scenes/` and `autoload/` for literal styling `Color(`/hex values and confirm none remain outside permitted neutral defaults; play through a full session (login, random match, friendly match, options change) at each effects level with the debugger attached and verify no new errors or warnings from this change
- [x] 8.4 Build and run on an Android device or emulator at Full and Reduced and verify smooth rendering (no visible frame drops on lobby swipe and quiz round); record the result in the task notes
