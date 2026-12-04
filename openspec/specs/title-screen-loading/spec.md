# title-screen-loading Specification

## Purpose

Displays startup loading progress with a texture background and progress bar, giving the player visual feedback that the game is initializing while session restoration and initial data loading occur in the background.

## Requirements

### Requirement: Title screen displays texture background
The title screen SHALL display a texture as a background element on the entire screen.

#### Scenario: Background renders on startup
- **WHEN** the title screen scene becomes visible
- **THEN** the background texture is displayed covering the full screen

### Requirement: Title screen displays progress bar
The title screen SHALL display a ProgressBar UI component that fills horizontally to show loading progress.

#### Scenario: Progress bar is visible
- **WHEN** the title screen scene becomes visible
- **THEN** a ProgressBar is displayed with initial value at 0%

### Requirement: Progress bar updates during loading
The title screen SHALL update the progress bar value as the app initializes and loads data (session restoration, user database queries, notifications, friends, and matches).

#### Scenario: Progress bar advances during initialization
- **WHEN** the title screen is active and initialization processes are running
- **THEN** the progress bar moves smoothly towards 50%, then towards targets of 65%, 75%, 90%, and 100% as startup milestones complete

#### Scenario: Baseline data is not required
- **WHEN** the player is signed out after the auth check
- **THEN** the baseline-data milestone is considered complete without waiting for a poll

#### Scenario: Progress bar reaches 100% when ready
- **WHEN** all initialization tasks complete successfully
- **THEN** the progress bar reaches 100% before navigation begins

### Requirement: Title screen does not block initialization
The title screen SHALL display and update progress concurrently with initialization; it SHALL NOT block or delay the initialization process.

#### Scenario: Loading happens in parallel
- **WHEN** the title screen is displayed
- **THEN** session restoration, user database access, and data loading occur asynchronously without waiting for UI updates

### Requirement: Player cannot interact during loading
The title screen SHALL be non-interactive during the loading process; the player cannot tap or interact with any UI elements until navigation occurs.

#### Scenario: UI is disabled during load
- **WHEN** the title screen is active and loading
- **THEN** the player cannot interact with any buttons or UI elements

### Requirement: Title screen transitions off-screen upon completion
The title screen SHALL be removed or hidden from the display once initialization completes and the app is ready to navigate to the next screen.

#### Scenario: Title screen is hidden after init
- **WHEN** initialization completes and navigation begins
- **THEN** the title screen is no longer visible; the next screen takes over

### Requirement: Neon Loading Presentation
The title screen SHALL show the animated background component and a glow-styled progress bar using color tokens. This presentation SHALL NOT delay initialization, SHALL remain non-interactive during loading, and SHALL degrade according to the effects level (static at Reduced, flat at Off).

#### Scenario: Loading at Full
- **WHEN** the app starts at Full
- **THEN** the title screen shows the animated background and glowing progress bar while progress advances

#### Scenario: Loading at Off
- **WHEN** the app starts at Off
- **THEN** the title screen shows a flat background and a plain token-colored progress bar
- **AND** initialization timing is unchanged
