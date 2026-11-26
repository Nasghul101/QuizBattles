## MODIFIED Requirements

### Requirement: One match card per active random match
The challenge page SHALL show one match card for each active or undismissed finished random-opponent match of the player, in addition to the search card.

#### Scenario: Opponent found
- **WHEN** the player's search is paired with another player
- **THEN** a new match card is instantiated for the new match
- **AND** the search card returns to the idle state so the player can search again

#### Scenario: Several matches
- **WHEN** the player has three active random-opponent matches
- **THEN** three match cards and one search card are shown

#### Scenario: Match finished
- **WHEN** a random-opponent match finishes
- **THEN** its match card remains visible to each player who has not dismissed it
- **AND** it shows a finished state rather than a turn
- **AND** the other cards are unchanged

#### Scenario: Player dismisses a finished match
- **WHEN** a player dismisses a finished random match
- **THEN** its card is removed from that player's challenge page
- **AND** remains available to the opponent until they dismiss it

#### Scenario: Matches restored on open
- **WHEN** the challenge page opens
- **THEN** a match card exists for every active or undismissed finished random-opponent match of the player
- **AND** each active match shows the state for its current turn
