# Visual Style (Neon)

The app's look is built from color tokens, effect components, and the Effects Level setting.

## Color tokens

Authored runtime UI colors use `data/color_codes.json`. Edit a hex value there and restart the game; the file is cached during a session. Re-export the app after editing it for a packaged build. Colors baked into image assets, the platform's launch splash, and inherited Godot default theme items without project overrides are not changed by the palette.

An entry such as `"Surface base": "@miscellaneous/App background"` is an alias: change the target value to update every token linked to it. Replace the alias with a hex value only if that role should be independent. `category_colors` and `miscellaneous` remain available to existing code.

Resolve colors in code with `Utils.resolve_token(section, name, fallback)`. Missing, invalid, and cyclic references emit a warning and use the fallback.

| Section | Tokens |
|---|---|
| `neon` | Neon cyan, Neon magenta, Neon violet, Neon white |
| `glow` | Glow primary, Glow secondary, Glow right answer, Glow wrong answer |
| `surfaces` | Surface base, Surface raised, Surface highlight, Surface muted, Grid line |
| `text` | Text primary, Text accent, Text highlight, Text highlight hover |
| `states` | Unread notification, Undefined category |
| `ui` | Additional theme, outline, menu, error, timer and gradient colors |

`PaletteBindings` applies `_palette_bindings` metadata on authored nodes, theme colors, StyleBoxes, shader materials and gradient stops as they enter the scene tree. The literal colors saved in scenes and themes are editor previews and fallbacks, not the runtime palette; the Godot editor does not automatically preview JSON changes. The third value of each binding is the original element opacity, multiplied by the token's alpha. Preserve bindings when editing scenes, and add bindings for new authored UI colors. For example, `{"bg_color": ["surfaces", "Surface raised", 1.0]}` binds a StyleBox background; gradient `colors` use an array of these bindings, one per stop. Dynamic colors should resolve tokens in code instead.

Performance rule: shared resources (themes, StyleBoxes, materials, gradients) are colored only once per session, tracked by instance. Never re-apply bindings to a shared `Theme` per node: every write emits `changed` and makes every Control using that theme update, which made screen loads and list rebuilds slow on Android.

## Effects Level

`EffectsSettings` (autoload) stores a device-local level (Options popup, `LocalCache` key `effects_level`).

| Level | Behavior |
|---|---|
| Full (default) | Pulsing glows, animated background, particle bursts, screen fades with subtle staggered element movement |
| Reduced | Static glows, static background, no particles/looping motion, short fade transitions |
| Off | Flat rendering, no glow/motion/particles, instant scene changes |

Functional feedback (correct/wrong colors, timer bar) is always visible. Components read `EffectsSettings.glow_enabled()`, `motion_enabled()`, `particles_enabled()` and react live to `level_changed`.

## Components (`scenes/ui/components/effects/`)

All are `class_name` nodes, so they show up in the editor's *Add Node* dialog.

- **`NeonGlow`** (`ColorRect`): add as a child of any non-container Control. Glow follows the parent's texture silhouette (TextureButton / TextureRect / NinePatchRect, including flip and stretch modes) or a chamfered rectangle. Exports: `color_section`, `color_token`, `intensity`, `radius`, `chamfer`, `pulse_enabled`, `pulse_amount`, `pulse_speed`, `silhouette_texture`. Runtime: `set_glow_color(Color)`, `set_color_token(name, section)`.
- **`NeonBackground`** (`ColorRect`): drop in as the first child of a screen. Procedural gradient + subtle edge glow + scrolling grid. Adjust `accent_strength` to tune the edge glow, or assign `pattern_texture` to replace the grid with your own tiling image.
- **`BurstEffect`** (`GPUParticles2D`): call `play_burst(color)`. Max 64 particles. Assign `particle_texture` to replace the built-in soft dot.
- **`MotionPresets`** (static helpers): `enter(nodes)`, `press(node)`, `pulse(node)`, `stop_pulse(node)`. Tune the constants at the top of the script.

`PopUp` (the popup base class) adds a glow behind every popup panel automatically (`neon_glow_enabled`, `glow_color_token`).

## Shared backgrounds

`Styles/App_Background_Stylebox.tres` is fully transparent. Screens with a `NeonBackground` draw the flat `Surface base` color at Off.

## Replacing assets

- Panel/button art: replace the PNG/SVG; `NeonGlow` follows the new silhouette automatically.
- Background pattern, particle sprite: assign the exports described above.
- Title wordmark: the title screen shows a text wordmark; put a logo texture on `TitleScreen/LoadingOverlay/VBoxContainer/TextureRect` and hide `WordmarkLabel`.

## Optional asset wishlist (never blocking)

UI sound effects (tap, correct, wrong, win), a seamless background pattern texture, a particle sprite, and a title wordmark/logo.

## Dev tools (`tools/`)

- `effects_selftest.tscn`: headless checks for tokens, setting, and components.
- `palette_selftest.tscn`: focused checks for aliases and palette bindings.
- `scenes/ui/test_ui/effects_showcase.tscn`: run directly to see every component at all three levels.
- `screen_preview.tscn`, `ui_tour.tscn`, `transition_check.tscn`: render screens/flows to PNGs in `user://` (the tour needs the Firebase emulators).
