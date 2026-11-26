## ADDED Requirements

### Requirement: Navigation Error Handling Without Bypassing Authentication
The register/login screen SHALL handle navigation failures without granting unauthenticated access to the main lobby.

#### Scenario: Handle a navigation failure
- **GIVEN** a scene transition from the register/login screen is initiated
- **WHEN** the transition fails
- **THEN** the error is logged
- **AND** the user remains on the register/login screen

## REMOVED Requirements

### Requirement: Back Navigation to Main Lobby
**Reason**: The main lobby requires authentication, so the register/login screen must not provide a back button that bypasses it.

**Migration**: Players complete registration, login, or password reset from the register/login screen.

### Requirement: Navigation Error Handling
**Reason**: Falling back to the main lobby on a navigation error can bypass authentication.

**Migration**: Log the failure and keep the user on the register/login screen.
