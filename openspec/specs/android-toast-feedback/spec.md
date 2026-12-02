# android-toast-feedback Specification

## Purpose

Provides brief, localized Android toast feedback for important foreground actions and connectivity outcomes without replacing existing in-game interfaces.

## Requirements

### Requirement: Native foreground toast delivery
On Android, the system SHALL present the selected feedback as a native, short-duration Android text toast while the app is in the foreground. Feedback events occurring while the app is not foregrounded SHALL NOT be replayed on return. Toasts SHALL NOT require notification permissions or create system-tray notifications.

#### Scenario: Android foreground feedback
- **WHEN** a selected event occurs while the Android app is foregrounded
- **THEN** a native Android text toast is requested with the corresponding localized message

#### Scenario: Background event
- **WHEN** a selected event occurs while the app is backgrounded
- **THEN** no toast is shown or queued for later

#### Scenario: Other platforms
- **WHEN** a selected event occurs on a non-Android platform
- **THEN** no native toast or new fallback UI is shown
- **AND** existing platform behavior remains unchanged

#### Scenario: Android delivery unavailable
- **WHEN** the Android toast bridge or activity is unavailable, or native delivery fails
- **THEN** the failure is logged without crashing or changing the outcome of the underlying operation

### Requirement: Explicit authentication feedback
The system SHALL request a toast for each completed explicit email/password login and Google sign-in attempt, distinguishing success from failure. It SHALL also report email account creation success or failure, including a password mismatch, and distinguish account creation followed by failed sign-in from full success. Automatic session restoration SHALL NOT produce a login toast.

#### Scenario: Explicit login succeeds
- **WHEN** an explicit email/password or Google sign-in completes successfully with a usable profile
- **THEN** a success toast is requested once for that action
- **AND** existing session handling and navigation continue unchanged

#### Scenario: Login fails
- **WHEN** an explicit login fails authentication, profile loading, or service access
- **THEN** a failure toast is requested once for that action
- **AND** it does not claim that authentication succeeded

#### Scenario: Registration cannot sign in
- **WHEN** email account creation succeeds but the subsequent sign-in fails
- **THEN** feedback states that the account was created but sign-in failed
- **AND** no full-success toast is requested

#### Scenario: Passwords do not match
- **WHEN** the player submits registration with mismatched passwords
- **THEN** a toast explains the mismatch and no account creation is attempted

#### Scenario: Session restoration
- **WHEN** an existing session is restored automatically at startup
- **THEN** no explicit login outcome toast is requested

### Requirement: Connection and queued-answer feedback
The system SHALL request feedback when the monitored connection changes from online to offline or from offline to online, and once when initially found offline. It SHALL request feedback for the first failed queued-answer sync attempt in a pending sync episode and for completion when all pending answers have synced. Connectivity feedback SHALL describe detected connection state without promising backend reachability.

#### Scenario: Initial offline state
- **WHEN** the app starts in the foreground and the initial monitored state is offline
- **THEN** one offline toast is requested, not another for each screen opened

#### Scenario: Connection state changes
- **WHEN** the foreground app detects a transition to offline or online
- **THEN** one toast describing the new detected state is requested
- **AND** existing connection popup, retry controls, and offline gameplay remain available

#### Scenario: Repeated sync retries
- **WHEN** queued-answer sync fails repeatedly before all pending answers have synced
- **THEN** only the first failure in that pending sync episode requests a failure toast
- **AND** retry behavior is unchanged

#### Scenario: Pending answers finish syncing
- **WHEN** all pending queued answers are confirmed synced
- **THEN** a sync-complete toast is requested
- **AND** a later independent sync episode can report its first failure

### Requirement: Player-initiated action feedback
The system SHALL request a toast when a random-opponent search fails and when sending a friend request succeeds or fails. The toast SHALL reflect the actual result rather than predicting an asynchronous outcome.

#### Scenario: Matchmaking request fails
- **WHEN** a player-initiated random-opponent search returns failure
- **THEN** a failure toast is requested without claiming that a match was created

#### Scenario: Friend request result
- **WHEN** sending a friend request completes
- **THEN** a success or failure toast matching the returned result is requested
- **AND** the existing friend and notification workflows remain unchanged

### Requirement: Readable, safe and restrained messages
Toast messages SHALL use the active UI locale and have translations for English, German, and Traditional Chinese. Messages SHALL NOT include passwords, tokens, raw backend errors, or other sensitive account data. Repeated requests for the same feedback event within five seconds SHALL be coalesced, except that distinct explicit user actions SHALL each receive their own result feedback.

#### Scenario: Localized message
- **WHEN** a selected toast is requested with German or Traditional Chinese active
- **THEN** its text uses the corresponding UI translation rather than a raw translation key

#### Scenario: Backend error contains sensitive text
- **WHEN** an operation returns an error containing account data or technical details
- **THEN** the toast uses a safe localized message rather than the raw error

#### Scenario: Duplicate passive events
- **WHEN** the same passive feedback event is requested repeatedly within five seconds
- **THEN** at most one toast is requested for that event in that interval

#### Scenario: Separate user attempts
- **WHEN** a player performs two separate explicit actions within five seconds
- **THEN** each completed action requests its own corresponding outcome toast
