## Purpose

Provides user-facing feedback when connection is lost, including visual status indicators and manual reconnection controls to keep users informed of network state.

## ADDED Requirements

### Requirement: Connection status popup scene exists
The system SHALL provide a reusable scene at `scenes/ui/components/connection_status_popup.tscn` that displays connection status and provides user controls.

#### Scenario: Scene is instantiated
- **WHEN** `connection_status_popup.tscn` is loaded
- **THEN** the scene contains a popup panel with connection status message
- **AND** a "Retry" button to manually trigger reconnection attempts
- **AND** a "Dismiss" button to hide the popup temporarily

### Requirement: Popup shows when connection is lost
Any screen that runs in the game (main lobby, gameplay, quiz) SHALL listen to `NetworkStatusMonitor.connection_state_changed` and show the connection status popup when connectivity is lost.

#### Scenario: Connection lost on home screen
- **WHEN** the player is on the main lobby screen with network connectivity
- **AND** NetworkStatusMonitor emits `connection_state_changed(false)`
- **THEN** the connection status popup is instantiated and shown
- **AND** displays message "No Connection" or similar user-friendly text
- **AND** remains visible until connection is restored or user dismisses it

#### Scenario: Connection lost during gameplay
- **WHEN** the player is in gameplay with network connectivity
- **AND** NetworkStatusMonitor emits `connection_state_changed(false)`
- **THEN** the connection status popup is shown as an overlay on the quiz screen
- **AND** gameplay continues (the player can still answer questions)
- **AND** the popup's "Retry" button is functional

### Requirement: Popup hides when connection is restored
When NetworkStatusMonitor emits `connection_state_changed(true)`, any visible connection status popup SHALL automatically hide.

#### Scenario: Automatic popup dismissal on reconnection
- **WHEN** the connection status popup is showing
- **AND** NetworkStatusMonitor emits `connection_state_changed(true)`
- **THEN** the popup is automatically hidden
- **AND** no manual user action is required

### Requirement: Retry button triggers reconnection attempt
The "Retry" button on the popup SHALL call `OfflineAnswerQueue.retry_all()` to manually trigger syncing of any pending answers.

#### Scenario: User presses retry
- **WHEN** the connection status popup is displayed
- **AND** the user taps the "Retry" button
- **THEN** `OfflineAnswerQueue.retry_all()` is called
- **AND** the button is temporarily disabled while retry is in progress
- **AND** feedback is shown (e.g., loading indicator or status text)

### Requirement: Popup shows sync status
The popup SHALL display the current sync status if there are pending answers to sync: e.g., "Syncing 3 answers..." or "Failed to sync 1 answer - Retrying in 5s".

#### Scenario: Display pending sync count
- **WHEN** the connection status popup is showing
- **AND** there are offline answers queued for sync
- **THEN** the popup displays the sync status (e.g., "Syncing 2 of 5 answers")
- **AND** updates in real-time as `OfflineAnswerQueue` emits sync signals
- **AND** shows countdown to next retry if a retry is scheduled

#### Scenario: Show successful sync completion
- **WHEN** offline answers were queued
- **AND** all answers are successfully synced
- **THEN** the popup displays success message (e.g., "All answers synced!")
- **AND** automatically hides after 2 seconds

### Requirement: Home screens disable action buttons when offline
The main lobby screen (and all its pages: duel, challenge, socials) SHALL listen to `NetworkStatusMonitor.connection_state_changed` and disable game-start buttons when offline.

#### Scenario: Buttons disabled when offline on lobby
- **WHEN** the player is on the main lobby screen
- **AND** has network connectivity
- **AND** NetworkStatusMonitor emits `connection_state_changed(false)`
- **THEN** "Play", "Find Opponent", and other game-start buttons are visually disabled
- **AND** pressing disabled buttons shows a tooltip or brief message: "No internet connection"
- **AND** cached match data and notifications remain visible (read-only)

#### Scenario: Buttons re-enabled when online on lobby
- **WHEN** game-start buttons are disabled (offline)
- **AND** NetworkStatusMonitor emits `connection_state_changed(true)`
- **THEN** game-start buttons are re-enabled
- **AND** players can again start new matches

### Requirement: Quiz screen allows play while offline
The quiz screen SHALL allow players to continue answering questions and submit answers even when offline (using `OfflineAnswerQueue`).

#### Scenario: Continue quiz during connection loss
- **WHEN** the player is actively answering questions in the quiz screen
- **AND** has an internet connection
- **AND** NetworkStatusMonitor emits `connection_state_changed(false)`
- **THEN** the quiz screen continues functioning normally
- **AND** the player can select answers and proceed to the next question
- **AND** the connection popup is shown as an overlay but gameplay is not blocked

#### Scenario: Answers submitted offline are queued
- **WHEN** the player submits an answer (presses a button) while offline
- **THEN** the answer is visually confirmed (button shows correct/incorrect feedback)
- **AND** the answer is queued by `OfflineAnswerQueue`
- **AND** the quiz proceeds to the next question
- **AND** no error dialog is shown to the player

### Requirement: Home screen shows offline indicator
When offline, home screens (main lobby) SHALL display a visual indicator (icon, banner, or text) showing "Offline" to make connection state obvious at a glance.

#### Scenario: Offline indicator visible on lobby
- **WHEN** the player is on the main lobby screen
- **AND** NetworkStatusMonitor indicates no connection
- **THEN** an offline indicator is visible in the header or top bar
- **AND** the indicator is removed when connection is restored
