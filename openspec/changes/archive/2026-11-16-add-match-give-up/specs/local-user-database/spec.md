## ADDED Requirements

### Requirement: Apply statistics for forfeited matches
For a forfeited match, the system SHALL process match statistics exactly once using the opponent of the participant who gave up as the winner, regardless of answer scores. The existing win, loss, streak, total-game, friend-win, and recorded-answer category rules SHALL apply, and match outcome and statistics SHALL be committed atomically.

#### Scenario: Giving up counts as a loss
- **GIVEN** an active match where Alice gives up against Bob
- **WHEN** forfeiture completes successfully
- **THEN** Bob receives one win and Alice receives one loss
- **AND** both total-game counts and the applicable streak and friend-win statistics are updated under the usual rules

#### Scenario: Count only recorded answers
- **GIVEN** a match with completed and unanswered rounds
- **WHEN** a player gives up and statistics are processed
- **THEN** category statistics count only recorded answers, without assigning answers to unplayed questions

#### Scenario: Atomic failure and retry
- **WHEN** the backend cannot commit forfeiture and statistics atomically
- **THEN** it reports failure without a partial match outcome or partial statistics update
- **AND** a later retry can process the match at most once
