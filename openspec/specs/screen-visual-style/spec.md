# screen-visual-style Specification

## Purpose
Defines the consistent modern neon look that every screen and popup must have by composing shared tokens and effect components, without changing screen behavior or structure.

## Requirements

### Requirement: Coverage
The following screens and popups SHALL adopt the neon style: title screen, main lobby (header, Challenge, Shop, Friendly Battle and Socials pages), navigation bar, account management, account registration, register/login, account popup, notifications popup, options popup, avatar chooser, setup screen, category popup, quiz screen, gameplay screen, result and answer review screens, yes/no popup, connection status popup and toasts.

#### Scenario: Every listed screen opens in the new style
- **WHEN** a tester opens each listed screen
- **THEN** it uses the animated background or token surfaces, token colors and shared effect components

### Requirement: Composed From Shared Components
Screens SHALL obtain glow, background, burst and motion exclusively through the shared effect components and presets, and SHALL NOT embed bespoke shader or tween code for styling.

#### Scenario: Adjust the look in one place
- **WHEN** a developer changes a glow intensity default or a color token
- **THEN** every screen using it updates without editing individual screens

### Requirement: Behavior and Structure Preserved
Restyling SHALL NOT change gameplay rules, scoring, backend calls, signals, or node names and paths that scripts reference. Existing assets SHALL continue to be used; replacing an asset file SHALL require no scene edits beyond the asset itself.

#### Scenario: Existing flows unchanged
- **WHEN** a player completes a full match against the emulator after the restyle
- **THEN** scores, turn order, results and persisted data match pre-change behavior

### Requirement: Legibility and Tap Targets
Text SHALL meet readable contrast against its background at every effects level, and tap targets SHALL NOT shrink compared with their pre-change size.

#### Scenario: Off level contrast
- **WHEN** the level is Off
- **THEN** all label and button text remains clearly legible against token surfaces

### Requirement: Key Moments Get Feedback
At Full, the following moments SHALL have visible feedback: a correct answer (glow plus burst), a wrong answer (glow flash), round and match win/loss/draw reveal, a new notification, and a selected navigation page.

#### Scenario: Correct answer feedback
- **WHEN** the player answers correctly at Full
- **THEN** the chosen answer glows in the right-answer color and a burst plays

#### Scenario: Wrong answer feedback
- **WHEN** the player answers incorrectly at Full
- **THEN** the chosen answer flashes in the wrong-answer color and no burst plays
