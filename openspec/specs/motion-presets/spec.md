# motion-presets Specification

## Purpose
Defines shared enter, press and pulse motion presets so screens feel consistently animated, are tuned in one place, and respect the player's effects level.

## Requirements

### Requirement: Shared Presets
The project SHALL provide named motion presets for enter, press and pulse, each with a documented duration, easing and amount, applicable to any Control without bespoke per-screen animation code.

#### Scenario: Apply a preset
- **WHEN** a screen applies the enter preset to a list of elements
- **THEN** each element animates in with the preset's duration and easing, staggered in order

### Requirement: Built On Existing Animation Component
Presets SHALL be usable through, or compatible with, the existing `Animation_Component` so that existing scenes using it continue to work unchanged.

#### Scenario: Existing scenes unchanged
- **WHEN** a scene already using `Animation_Component` loads
- **THEN** its behavior is unchanged

### Requirement: Effects Level Behavior
At Full presets SHALL animate as designed. At Reduced they SHALL collapse to short opacity fades with no looping. At Off they SHALL apply the end state immediately.

#### Scenario: Off applies end state
- **WHEN** the level is Off and the enter preset is applied
- **THEN** elements are immediately at their final position and opacity

### Requirement: Input Never Blocked
Motion SHALL NOT block or delay input handling beyond the preset duration, and animated elements SHALL be interactive at their final position as soon as the animation ends.

#### Scenario: Tap during enter
- **WHEN** the player taps a button after its enter animation finishes
- **THEN** the tap registers normally
