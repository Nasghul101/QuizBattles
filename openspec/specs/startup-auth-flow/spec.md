# startup-auth-flow Specification

## Purpose

Handles the startup authentication and navigation flow: checks whether the player is logged in on app launch, navigates to the main lobby if logged in, or to the register/login screen if not, and ensures all data is fully loaded before any navigation occurs.

## Requirements

### Requirement: Startup checks login status
On app startup, the system SHALL determine whether the player is already logged in (has an active, restored Firebase Auth session).

#### Scenario: Check for existing login session
- **WHEN** the app starts and initialization begins
- **THEN** the system queries Firebase Auth to check for a valid session

#### Scenario: Session restoration succeeds
- **WHEN** a previous session exists and can be restored
- **THEN** the system recognizes the player as logged in

#### Scenario: No session exists or restoration fails
- **WHEN** no session exists or restoration fails
- **THEN** the system recognizes the player as not logged in

### Requirement: Startup waits for initialization to complete
The system SHALL NOT navigate to the next screen until all initialization tasks are complete: session restoration, LocalCache setup, LiveUpdateService baseline poll, and any required user data loading.

#### Scenario: Navigate only after all tasks complete
- **WHEN** the app starts and begins initialization
- **THEN** the system waits for session restoration, LocalCache session_restore_finished signal, and LiveUpdateService baseline poll completion before proceeding

#### Scenario: Navigation is delayed if init is slow
- **WHEN** initialization takes longer than expected
- **THEN** the title screen remains visible until all tasks complete

### Requirement: Logged-in player navigates to main lobby
If the player is logged in and all initialization is complete, the system SHALL navigate to the main lobby screen.

#### Scenario: Navigate to lobby for logged-in user
- **WHEN** the app starts, initialization completes, and the player is logged in
- **THEN** the system navigates to the main_lobby_screen

#### Scenario: Player arrives at main lobby with data ready
- **WHEN** navigation to main lobby occurs
- **THEN** the selected page, friends list, active matches, and notification indicator are initialized before the lobby is revealed

#### Scenario: Lobby initializes behind the title screen
- **WHEN** a signed-in player's lobby is being prepared
- **THEN** the title screen remains visible and the lobby cannot receive player input until its initial UI loading is complete

### Requirement: Unauthenticated player navigates to register/login
If the player is not logged in and all initialization is complete, the system SHALL navigate to the register/login screen.

#### Scenario: Navigate to auth screen for unauthenticated user
- **WHEN** the app starts, initialization completes, and the player is not logged in
- **THEN** the system navigates to the register_login_screen

#### Scenario: Player cannot proceed until completing auth
- **WHEN** the register/login screen is displayed
- **THEN** the player must complete registration or login before accessing the main lobby

### Requirement: Navigation happens exactly once
The startup auth and navigation flow SHALL execute exactly once per app launch, transitioning from title screen to either main lobby or register/login screen, and not re-triggering during normal gameplay.

#### Scenario: Navigation occurs only at startup
- **WHEN** the app starts and initialization completes
- **THEN** the system navigates to the appropriate screen exactly once

#### Scenario: No re-navigation after initial flow
- **WHEN** the player is already playing the game
- **THEN** the startup auth flow does not re-trigger or cause unexpected navigation

### Requirement: Navigation failures are handled
If navigation to the target screen fails, the system SHALL handle the error gracefully and remain on the title screen or log the error without crashing.

#### Scenario: Navigation error handling
- **WHEN** navigation to main lobby or register/login fails
- **THEN** the error is logged and the app remains in a stable state

### Requirement: Register/login screen blocks lobby access
The register/login screen SHALL not provide navigation back to the main lobby screen (no back button), preventing unauthenticated players from bypassing authentication to access the lobby.

#### Scenario: No back button on register/login screen
- **WHEN** the player is on the register/login screen
- **THEN** no back button is present; the player cannot navigate to the main lobby

#### Scenario: Player must complete auth to proceed
- **WHEN** the player is on the register/login screen
- **THEN** the only forward path is to complete registration, login, or use the password reset flow
