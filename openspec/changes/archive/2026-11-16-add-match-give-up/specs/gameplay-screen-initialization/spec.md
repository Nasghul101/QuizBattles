## ADDED Requirements

### Requirement: Give up an active match
The gameplay screen SHALL use the existing give-up confirmation to let either participant end an active match, including when it is the other player's turn. Confirming SHALL award the win to the other participant, irrespective of the current scores.

#### Scenario: Confirm giving up
- **GIVEN** a player is viewing an active match
- **WHEN** the player confirms Yes in the give-up popup and the operation succeeds
- **THEN** the match is finished and the existing finish popup announces the opponent as winner
- **AND** the play action is unavailable

#### Scenario: Cancel giving up
- **WHEN** the player selects No in the give-up popup
- **THEN** the popup closes and the match remains unchanged

#### Scenario: Give-up request fails
- **WHEN** the give-up operation fails
- **THEN** the error is surfaced and the screen does not announce a successful forfeiture
- **AND** the player can retry or leave the popup without losing the match

#### Scenario: Reopen a forfeited match
- **GIVEN** a match was finished by a participant giving up
- **WHEN** either participant opens the finished match
- **THEN** the finish popup announces the participant who did not give up as winner
- **AND** the existing per-player dismissal flow remains available

#### Scenario: Ordinary match result
- **GIVEN** a finished match has no forfeiture outcome
- **WHEN** the finish popup is displayed
- **THEN** the winner or draw continues to be determined from the normal scores
