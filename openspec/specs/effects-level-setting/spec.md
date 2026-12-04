# effects-level-setting Specification

## Purpose
Lets players choose how much visual effect and motion the app shows, so the flashy neon style stays optional, accessible and performance-friendly on mobile.

## Requirements

### Requirement: Effects Level Values
The app SHALL support three effects levels: Full, Reduced and Off. The default SHALL be Full. The level SHALL be device-local and SHALL NOT be written to Firebase.

#### Scenario: First launch
- **WHEN** the app launches with no stored effects level
- **THEN** the effects level is Full

#### Scenario: Level persists
- **WHEN** the player selects Reduced and relaunches the app
- **THEN** the effects level is Reduced

### Requirement: Level Change Notification
Changing the effects level SHALL notify all live effect components immediately, without requiring a scene reload.

#### Scenario: Live update
- **WHEN** the player changes the level while effect components are visible
- **THEN** those components update to the new level within the same frame

### Requirement: Level Semantics
Effect components SHALL behave as follows. **Full:** all glows, looping pulses, animated backgrounds, particle bursts and decorative transitions are active. **Reduced:** glows are static, looping motion and particle bursts are disabled, and transitions are short fades. **Off:** no glow shaders, no decorative motion and no particles; screens render flat with token colors and screen changes are instant or a minimal fade. Functional feedback (correct/wrong color, selection state, timer progress) SHALL remain visible at every level.

#### Scenario: Reduced disables loops and particles
- **WHEN** the level is Reduced
- **THEN** looping pulse animations and particle bursts do not play
- **AND** static glows remain

#### Scenario: Off is flat but fully usable
- **WHEN** the level is Off
- **THEN** no glow shader or decorative animation is active
- **AND** correct and wrong answers are still distinguishable by color
- **AND** the quiz timer bar still shows remaining time
