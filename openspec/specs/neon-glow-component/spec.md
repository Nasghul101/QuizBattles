# neon-glow-component Specification

## Purpose
Provides a reusable, independent component that adds a neon glow and optional pulsing outline to any UI element, colored from tokens and scaled by the effects level.

## Requirements

### Requirement: Attachable Glow Component
The glow component SHALL be attachable to any Control or textured node as a child or sibling scene/script without changing the host's layout, node name, or signals. Removing the component SHALL return the host to its original appearance.

#### Scenario: Attach and remove
- **WHEN** the glow component is added to a button and later removed
- **THEN** the button's size, position and signals are unchanged in both states

### Requirement: Token-Driven Configuration
The glow color SHALL be set by a color token name (not a literal color) and SHALL be changeable at runtime. Intensity, radius, pulse speed and pulse enabled SHALL be editor-configurable exports.

#### Scenario: Retint at runtime
- **WHEN** a quiz screen sets the glow to the active category color
- **THEN** the glow renders in that color without recreating the component

### Requirement: Builds On Existing Outline Shader
The component SHALL reuse the existing predefined outline shader behavior for pre-rendered outline textures and SHALL NOT break existing users of that shader.

#### Scenario: Existing outline users unaffected
- **WHEN** the answer button or navigation bar uses the predefined outline shader directly
- **THEN** it renders exactly as before this change

### Requirement: Effects Level Aware
The component SHALL render a pulsing glow at Full, a static glow at Reduced, and no glow at Off.

#### Scenario: Level Off
- **WHEN** the effects level is Off
- **THEN** the component draws nothing and has no per-frame cost

### Requirement: Mobile Performance
The glow SHALL be implemented without per-frame script work and SHALL use at most one extra draw pass per host.

#### Scenario: Idle cost
- **WHEN** the glow is static
- **THEN** no script `_process` runs for it
