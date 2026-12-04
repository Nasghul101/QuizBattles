# animated-background-component Specification

## Purpose
Provides a procedural animated neon background (gradient plus technical grid or line motif) that any screen can drop in, replacing flat panels without requiring new art.

## Requirements

### Requirement: Drop-In Background Scene
The background SHALL be a standalone scene that fills its parent, ignores mouse input, and draws behind all screen content. Screens SHALL be able to adopt it by instancing it in place of their flat background panel.

#### Scenario: Instance on a screen
- **WHEN** the background scene is instanced as the first child of a screen
- **THEN** it covers the screen, content renders above it, and taps pass through to the content

### Requirement: Token-Based Palette and Replaceable Pattern
Its gradient and line colors SHALL come from color tokens. An optional pattern texture export SHALL replace the procedural grid when assigned, and clearing it SHALL restore the procedural grid.

#### Scenario: Swap pattern asset
- **WHEN** a developer assigns a texture to the pattern export
- **THEN** the texture is used instead of the procedural grid with no code change

### Requirement: Effects Level Behavior
At Full the background SHALL animate slowly. At Reduced it SHALL render a static frame. At Off it SHALL render a flat `App background` token color.

#### Scenario: Off renders flat
- **WHEN** the effects level is Off
- **THEN** the background is a single solid token color with no shader running

### Requirement: Low Cost
The animation SHALL be computed in a single fragment shader pass with no per-frame script work.

#### Scenario: No script updates
- **WHEN** the background animates at Full
- **THEN** only shader time advances; no GDScript `_process` is active for it
