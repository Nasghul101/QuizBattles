## Context

See proposal.md for motivation. Current state relevant to the approach:

- Colors: `data/color_codes.json` has `category_colors` and `miscellaneous` (App background `#25002B`, App foreground `#31003E`, App white `#FBDCF3`, App background highlighted `#7F3795`, Notification cyan `#17D7FF`, Right/Wrong answer, etc.). `Utils.get_color_codes()` re-opens and re-parses the file on every call; `resolve_misc_color()` and `resolve_category_color()` wrap it. A handful of scripts hardcode colors (`name_display_button.gd`, `main_lobby_screen.gd`, `socials_page.gd`).
- Look: art is chamfered dark-purple panels with pink-white outlines and cyan glow (`assets/ui/*`, `BaseTexture_Atlas.png`). Existing effects: `predefined_outline_shader.gdshader` (outline recolor + rotating pulse), `trailing_progress_bar.gdshader`, `Animation_Component` (press/enter/visible/movement tweens), `GradientLabel`.
- Settings: `LocalCache` already stores device-local settings via `get_setting/set_setting` and defaults in `DEFAULT_SETTINGS`; the Options popup in `account_management_screen.gd` has a single load/apply/reset path.
- Transitions: `TransitionManager` fades a black `ColorRect` on a `CanvasLayer` (layer 100) with a mouse-ignoring overlay.
- Project constraints (`openspec/config.yaml`): mobile-first, 2D only, "visual effects must be optional", "avoid aggressive animations", no hardcoded colors/themes in logic, composable replaceable components, inline UID on the first line of new `.gd` files.
- Tooling: `Styles/BasicTheme.tres` is a large (~4 MB) theme resource; the running game window is not exposed to UI Automation, so visual checks go through the editor's embedded Game view or manual play.

## Goals / Non-Goals

**Goals:**
- One data file defines all colors; one effects level controls all decoration.
- Effects are small, independent scenes/scripts that a developer can retune or replace by editing exports, tokens or one asset file.
- Every screen looks modern and neon without behavioral changes.

**Non-Goals:**
- No gameplay, scoring, Firebase, matchmaking or question changes.
- No new art or audio is required; sound and haptics are out of scope.
- No new theming engine or runtime theme switching (monetization UI themes remain future work).
- No redesign of layouts or navigation structure.

## Decisions

### 1. Extend `color_codes.json` additively and cache it
Add sections (e.g. `neon`, `surfaces`, `text`, `states`) using the file's existing Title-case-with-spaces key style; keep `category_colors` and `miscellaneous` untouched. Cache the parsed dictionary inside `Utils` on first use and add a `resolve_token(section, name, fallback)` helper that warns once per missing token. New tokens alias existing ones where they already exist (cyan = `Notification`) to keep one value per concept.
*Alternatives:* a Godot `Resource`/Theme for colors (rejected: user asked for color_codes.json as the documented source and it is easy to edit and diff); a new autoload for tokens (rejected: `Utils` already owns color lookups and callers use it).

### 2. `EffectsSettings` autoload owns the Effects Level
A small autoload reads `effects_level` from `LocalCache` on `_ready` (after cache load), exposes `level` plus helper predicates (`glow_enabled()`, `motion_enabled()`, `particles_enabled()`), and emits `level_changed`. All effect components connect to the signal and re-apply immediately. Stored as a string/int enum in `DEFAULT_SETTINGS`.
*Alternatives:* put it in `GlobalSignalBus` (rejected: mixes state with signals); have each component read `LocalCache` (rejected: no live updates, duplicated logic).

### 3. Effect components live under `scenes/ui/components/effects/`
Each is a self-contained scene or script with exports and no knowledge of any screen:
- `NeonGlow` – wraps a ShaderMaterial/overlay on its host; color by token name; builds on the existing outline shader via a shared include or a sibling glow shader so existing outline users are untouched.
- `NeonBackground` – single full-rect `ColorRect` with a procedural gradient + grid fragment shader; optional pattern texture export.
- `BurstEffect` – `GPUParticles2D` one-shot with a procedurally created default texture and a texture export.
- `MotionPresets` – a script that exposes `enter(nodes, stagger)`, `press(node)`, `pulse(node)` using tweens; respects `EffectsSettings`; `Animation_Component` stays as is.
*Alternatives:* extend `Animation_Component` with everything (rejected: bloats a working component and mixes behavior with decoration); per-screen code (rejected: defeats replaceability).

### 4. Reduced/Off are first-class, not afterthoughts
Every component implements three behaviors keyed on `EffectsSettings.level`, tested per component. At Off nothing draws and no `_process`/shader time runs; functional feedback (answer color, timer) always remains.

### 5. Restyle by composition, keep node names and paths
Screens add or swap child instances (background, glow, motion) and adjust token colors and theme styleboxes; scripts that use absolute node paths (documented in `architectural-documentation`) must keep working. Fixed asset images stay; replacing them requires only swapping the file.

### 6. Transition: shader-driven cover on the existing CanvasLayer
Keep `TransitionManager` structure (CanvasLayer 100, tween, `change_scene` API and parameter passing) and change only the overlay visual (token-colored neon wipe via a shader on the same `ColorRect`). Level-dependent durations: Full ≤ 1.0 s total, Reduced ≤ 0.4 s, Off immediate.

### 7. Fix the `network_status_monitor.gd` error first
`_has_local_addresses` raises "Nonexistent function 'starts_with' in base 'String'" at startup (line 79, untyped `addr` iterating `IP.get_local_addresses()`), pausing every debug session. The root cause is not yet confirmed (possibly Godot 4.7.1 behavior on an untyped Variant); investigate first, then fix, most likely with typed `String` iteration or an equivalent check, and verify the debugger no longer breaks. This blocks every launch under the debugger, so it is done before visual work. It is a bug fix, not a behavior change.

### 8. Delivery order
Foundation (tokens, setting, components) → shared pieces applied to quiz/gameplay (most visible, existing shader usage) → remaining screens and popups → docs and QA. Each step leaves the app runnable.

## Risks / Trade-offs

- [Mobile performance with many glows/backgrounds] → procedural single-pass shaders, no per-frame GDScript, particle cap of 64, Reduced/Off levels, test on a real Android build.
- [Looks too aggressive vs. project constraint] → effects default to restrained intensity; Reduced and Off available; intensity values live in exports so they can be tuned.
- [Large touch surface: every screen] → keep structure intact, restyle in batches, run an emulator match after each batch.
- [Token explosion] → add tokens only when a color is used in more than one place or by a component; alias instead of duplicating.
- [`BasicTheme.tres` is huge and merge-prone] → make minimal, targeted style changes and prefer component-level styling over bulk theme edits.
- [Visual verification is manual] → add a small effects showcase scene (like `animation_test.tscn`) to check each component at all three levels without logging in.
- [Existing `.tscn` UID warnings and unrelated lint warnings in the debugger] → left alone unless touched by this change.

## Migration Plan

1. Land the `network_status_monitor.gd` fix and the token/cache work; app behavior unchanged.
2. Add `effects_level` default; existing caches gain it on load.
3. Introduce components with no screen using them yet, verify in the showcase scene.
4. Restyle screens in batches; each batch verified against the emulators.
Rollback: git revert per batch; data changes are additive (`color_codes.json`, one cache key) and ignored by older builds.

## Assumptions (minor, recorded rather than asked)

- Default level is Full; Options control is a simple three-option selector in the existing popup.
- Final neon palette values are chosen during implementation from the existing palette family (cyan `#17D7FF`, magenta/pink, violet, `App white`) and validated visually; they are documented in `color_codes.json` and `docs/visual_style.md`.
- Optional asset wishlist (swappable, non-blocking): UI sound effects, a seamless background pattern texture, a particle sprite, and a logo/wordmark for the title screen.
