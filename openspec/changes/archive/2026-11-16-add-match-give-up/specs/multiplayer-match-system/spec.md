## ADDED Requirements

### Requirement: Persist an authoritative forfeiture outcome
The multiplayer match system SHALL persist a forfeiture outcome and finished status for an active match such that both participants see the same winner after reopening it. The giving-up participant SHALL be identified from the authenticated caller, and the winner SHALL be the other participant. Existing answer data SHALL NOT be fabricated or rewritten to determine the winner.

#### Scenario: Forfeit regardless of existing score
- **GIVEN** an active match where the giving-up player has a higher score or the scores are tied
- **WHEN** that player successfully gives up
- **THEN** the match is finished with the other participant as winner
- **AND** previously stored answers are retained

#### Scenario: Reject nonparticipant
- **WHEN** an unauthenticated caller or a nonparticipant attempts to give up a match
- **THEN** the request is rejected without changing the match or either participant's statistics

#### Scenario: Competing finalization or repeated confirmation
- **GIVEN** a forfeiture and another completion request compete, or a request is repeated
- **WHEN** the requests are resolved
- **THEN** at most one final outcome is committed
- **AND** later requests do not replace the committed outcome or process statistics again

#### Scenario: Stale match update after forfeiture
- **GIVEN** a match has been finished by forfeiture
- **WHEN** a participant attempts to save an older active copy of the match
- **THEN** the finished outcome and processed statistics remain unchanged
- **AND** a valid participant can still dismiss the finished match

#### Scenario: Match modes
- **WHEN** either participant gives up an active friend or random match
- **THEN** the same forfeiture and finished-match rules apply
