## Purpose

Enables the quiz screen to operate fully offline after questions are pre-loaded, allowing players to continue gameplay and answer questions without active network connectivity while flagging answers for later sync.

## ADDED Requirements

### Requirement: Quiz screen runs fully offline
The quiz screen SHALL continue to function and allow answer submission when the device has no network connectivity, as long as questions have been loaded before the connection was lost.

#### Scenario: Answer questions while offline
- **WHEN** the player has started a quiz with questions pre-loaded
- **AND** NetworkStatusMonitor indicates no connectivity
- **THEN** the quiz screen displays questions normally
- **AND** answer buttons are interactive
- **AND** the timer functions normally
- **AND** answer feedback (correct/incorrect) is shown immediately
- **AND** progression to next question works as normal

#### Scenario: Complete round while offline
- **WHEN** the player is answering questions offline
- **AND** completes all questions in the round
- **THEN** the round completes and displays results (computed locally)
- **AND** the player can proceed to the next round
- **AND** gameplay is not interrupted by connection loss

### Requirement: Offline answers are flagged for pending sync
Every answer submitted while offline SHALL be tagged with an offline flag and stored separately so that when sync occurs, the backend knows these answers were submitted offline.

#### Scenario: Mark answers as submitted offline
- **WHEN** the player submits an answer while `NetworkStatusMonitor.is_connected` is `false`
- **THEN** the answer object is flagged with `{"submitted_offline": true, "submitted_at": timestamp}`
- **AND** the answer is queued in `OfflineAnswerQueue`
- **AND** the quiz screen shows no error or warning to the player

### Requirement: Gameplay screen persists incomplete matches with offline answers
When a match is in progress and the player closes the app (or the app crashes), the match state INCLUDING any offline answers submitted SHALL be persisted locally and restored on app restart.

#### Scenario: Restart app mid-match with offline answers
- **WHEN** the player is in the middle of a match
- **AND** has submitted some answers while offline
- **AND** closes the app or the app crashes
- **WHEN** the app restarts
- **THEN** the match is restored with all previously submitted answers intact
- **AND** the `OfflineAnswerQueue` is restored from disk with pending sync items
- **AND** gameplay can resume from where it left off

### Requirement: Quiz screen timer works offline
The countdown timer on the quiz screen SHALL function normally when offline, using local time tracking rather than relying on network synchronization.

#### Scenario: Timer countdown while offline
- **WHEN** a quiz question is displayed with a time limit (e.g., 30 seconds)
- **AND** the device has no network connectivity
- **THEN** the countdown timer functions normally
- **AND** the timer bar visually decreases from full to empty as time passes
- **AND** timeout behavior (auto-select random answer) works as normal

### Requirement: Answer submission does not require network
Submitting an answer (selecting a button) SHALL complete immediately without waiting for a network round-trip, even if offline.

#### Scenario: Immediate answer feedback while offline
- **WHEN** the player taps an answer button while offline
- **THEN** visual feedback (correct/incorrect styling) appears immediately (no latency)
- **AND** the answer is recorded locally
- **AND** the system proceeds to the next question without network delay
- **AND** no loading spinner or wait dialog is shown

### Requirement: Gameplay screen computes round results locally
When a round completes (both players have answered all questions), the round result screen SHALL display scores and results based on locally-stored answer data, not requiring real-time sync.

#### Scenario: Show round results locally
- **WHEN** both players have submitted all answers for a round
- **AND** the device is offline
- **THEN** the round result screen displays:
  - Player 1 and Player 2 names
  - Each question with correct answer highlighted
  - Points awarded to each player
  - Round-to-date score total
- **AND** all data is computed from local match state

### Requirement: Match state includes pending sync indicator
The local match state SHALL track which answers are pending sync to Firebase (not yet successfully uploaded).

#### Scenario: Track sync status in match state
- **WHEN** answers are submitted offline and queued for sync
- **THEN** the match data includes a `pending_sync_answers` array
- **AND** each answer in the array tracks: match_id, round, question_index, selected_answer, timestamp
- **AND** when an answer is successfully synced, it is removed from `pending_sync_answers`

### Requirement: Category selection works offline
The category chooser screen (where players select categories for rounds) SHALL allow category selection while offline and store the selection locally.

#### Scenario: Select category while offline
- **WHEN** the player reaches category selection in a round
- **AND** the device is offline
- **THEN** categories are displayed (from pre-loaded question data)
- **AND** the player can tap to select a category
- **AND** the selection is recorded locally
- **AND** questions for the selected category are displayed

### Requirement: Gameplay continues after offline match completion
When a match is completed offline (all rounds answered), the final result screen SHALL display locally-computed statistics and allow players to dismiss and return to the lobby, even if connection is not yet restored.

#### Scenario: Finish match while offline
- **WHEN** the final round is completed with all answers submitted
- **AND** the device is offline
- **THEN** the final result screen displays both players' scores and winner
- **AND** the player can tap "Back to Lobby" or dismiss the screen
- **AND** no error occurs due to inability to sync immediately
- **AND** sync occurs automatically when connection is restored
