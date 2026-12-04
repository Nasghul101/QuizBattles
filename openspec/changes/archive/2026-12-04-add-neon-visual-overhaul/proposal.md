## Why

The app already has a distinctive technical-neon identity (chamfered panels, pink-white outlines, cyan glow, outline/trailing-bar shaders), but it is applied unevenly: most screens are flat purple panels, effects exist only on a few components, a few colors are hardcoded in scripts, and screen changes are a plain black fade. The goal is a modern, flashy feel across the whole app while keeping the neon look, with colors documented in one place and effects built as small replaceable components so assets and tuning can change later without touching screens.

## What Changes

- Extend `data/color_codes.json` with documented semantic tokens (neon accents, glow, surfaces, text, state colors) while keeping the existing `category_colors` and `miscellaneous` keys unchanged. Cache the parsed file instead of re-reading it on every lookup, since effects will query it frequently.
- Remove hardcoded colors from scripts (e.g. gold in `name_display_button.gd`, yellow in `main_lobby_screen.gd`, gray fallback in `socials_page.gd`) in favor of tokens.
- Add reusable, independent effect components: neon glow, animated procedural background, particle burst, and shared motion presets (enter, press, pulse). All are procedural (shaders, gradients, GPU particles, tweens); no new art is required.
- Add a device-local **Effects Level** setting (Full / Reduced / Off), stored in `LocalCache`, exposed in the Options popup, and honored by every effect component.
- Replace the black fade in `TransitionManager` with a neon-styled transition (e.g. glow wipe) that respects the Effects Level.
- Restyle all screens (title, lobby and its four pages, navigation bar, account screens and popups, setup, quiz, gameplay, result/review, popups, notifications) using the tokens and shared components. Visual/UX only; no gameplay, scoring, backend, or Firebase changes.
- Fix the existing runtime error in `autoload/network_status_monitor.gd` (`_has_local_addresses`) that halts every debug launch at a debugger break, since it blocks visual verification.
- Add `docs/visual_style.md` documenting tokens, effect components, how to swap assets, and an optional asset wishlist (e.g. sound effects, background pattern texture, particle sprite) delivered as swappable placeholders that never block the work.

## Capabilities

### New Capabilities
- `color-tokens`: Documented semantic color tokens in `color_codes.json`, cached lookup API, and the rule that scripts/scenes must not hardcode colors.
- `effects-level-setting`: Full / Reduced / Off device setting, its runtime service and change signal, and how effect components must react to each level.
- `neon-glow-component`: Reusable glow/outline-pulse component and shader wrapper built on the existing outline shader, driven by color tokens.
- `animated-background-component`: Procedural animated neon background (gradient + technical grid/lines) usable on any screen.
- `burst-effect-component`: One-shot GPU particle burst for feedback moments (correct answer, win, new notification), with replaceable particle texture.
- `motion-presets`: Shared enter/press/pulse motion presets that build on `Animation_Component` and honor the Effects Level.
- `screen-visual-style`: Per-screen requirements that every screen uses tokens and shared components and keeps its structure and node names intact.

### Modified Capabilities
- `scene-transition-manager`: Transition visual changes from black fade to neon transition; still fade-equivalent under Reduced and instant-safe under Off.
- `account-options-menu`: Adds the Effects Level option to the single load/apply/reset path.
- `local-device-cache`: Adds the `effects_level` device setting to the default settings.
- `answer-button-component`: Correct/wrong/pressed states use tokens and trigger glow/burst feedback.
- `title-screen-loading`: Title screen uses the animated background and glow-styled progress bar.

## Impact

- **Data:** `data/color_codes.json` (additive); `autoload/local_cache.gd` default settings.
- **Code:** `autoload/utils.gd` (cached token lookup), new autoload for Effects Level, `autoload/transition_manager.gd`, `autoload/network_status_monitor.gd` (bug fix), new `scenes/ui/components/effects/` scenes and scripts, new shader(s) in `shaders/`, restyled `.tscn`/`.gd` files across `scenes/ui/**`, `Styles/BasicTheme.tres`.
- **Localization:** new Options label keys in `localization/ui_translations.csv` (en, de, zh_TW).
- **Docs:** new `docs/visual_style.md`; `color_codes.json` `_note` fields updated.
- **Not affected:** Firebase, matchmaking, scoring, question data, existing node names/paths referenced by scripts.
- **Risk:** Mobile performance (mitigated by Effects Level and procedural-only effects); visual verification is manual because the game window is not exposed to UI Automation.
