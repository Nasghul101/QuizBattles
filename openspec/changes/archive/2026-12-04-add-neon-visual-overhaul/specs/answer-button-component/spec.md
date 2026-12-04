## ADDED Requirements

### Requirement: Token-Driven Answer State Feedback
The `AnswerButton` SHALL resolve its pressed, correct and wrong state colors from color tokens (`Right answer`, `Wrong answer`, and the neon accent), and SHALL use the shared glow component for state feedback. At Full, a correct answer SHALL also trigger the burst effect; at Reduced and Off the state color alone SHALL indicate correctness. Existing public methods and signals SHALL remain unchanged.

#### Scenario: Correct answer at Full
- **WHEN** an answer is marked correct at Full
- **THEN** the button shows the right-answer token color with a glow
- **AND** a burst plays

#### Scenario: Wrong answer at Off
- **WHEN** an answer is marked wrong while the level is Off
- **THEN** the button shows the wrong-answer token color with no glow or animation

#### Scenario: Existing API intact
- **WHEN** the answer review screen calls the existing outline color and pulsating color methods
- **THEN** they behave as before
