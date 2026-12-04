## ADDED Requirements

### Requirement: Neon Loading Presentation
The title screen SHALL show the animated background component and a glow-styled progress bar using color tokens. This presentation SHALL NOT delay initialization, SHALL remain non-interactive during loading, and SHALL degrade according to the effects level (static at Reduced, flat at Off).

#### Scenario: Loading at Full
- **WHEN** the app starts at Full
- **THEN** the title screen shows the animated background and glowing progress bar while progress advances

#### Scenario: Loading at Off
- **WHEN** the app starts at Off
- **THEN** the title screen shows a flat background and a plain token-colored progress bar
- **AND** initialization timing is unchanged
