# account-deletion Specification

## Purpose

Defines the account deletion workflow, including user confirmation, match forfeiture, complete profile deletion from Firestore, session termination, and navigation to the login screen to prevent accidental re-login during the deletion process.

## ADDED Requirements

### Requirement: Display Delete Account Button on Account Management Screen
The account management screen SHALL provide a "Delete Account" button that allows the user to initiate account deletion.

**Rationale:** Users need a discoverable, accessible way to remove their account from the system.

#### Scenario: Delete Account button is visible
**WHEN** the account management screen is displayed  
**THEN** a "Delete Account" button SHALL be present and visible to the user

### Requirement: Show Account Deletion Confirmation Popup
When the Delete Account button is pressed, the system SHALL show a confirmation popup with a clear warning that deletion is permanent and irreversible.

**Rationale:** Prevent accidental account deletion by requiring explicit user confirmation.

#### Scenario: Confirmation popup appears on button press
**GIVEN** the account management screen is displayed  
**WHEN** the user presses the "Delete Account" button  
**THEN** a confirmation popup SHALL appear  
**AND** the popup SHALL display text indicating the action is permanent and cannot be undone  
**AND** the popup SHALL provide "Yes" and "No" buttons

#### Scenario: Cancelling deletion returns to account management
**GIVEN** the deletion confirmation popup is visible  
**WHEN** the user presses the "No" button  
**THEN** the popup SHALL close  
**AND** the account management screen SHALL remain visible  
**AND** no deletion operation SHALL occur

### Requirement: Forfeit All Active Matches Before Deletion
When the user confirms account deletion by pressing "Yes" on the confirmation popup, the system SHALL forfeit all active matches for the user using the existing cloud function.

**Rationale:** Ensure active matches are properly finalized and the opposing player is not left in a hanging state; use the existing forfeit mechanism for consistency.

**Cross-reference:** Uses `UserDatabase.forfeit_match()` with `FORFEIT_MATCH_FUNCTION` cloud function for each active match.

#### Scenario: Forfeit each active match
**GIVEN** user "Player123" is signed in and has 3 active matches  
**AND** the deletion confirmation popup is showing  
**WHEN** the user presses "Yes"  
**THEN** `UserDatabase.forfeit_match()` SHALL be called for each active match  
**AND** each opponent SHALL receive notification that the match was forfeited  
**AND** the system SHALL wait for all forfeit operations to complete before proceeding to deletion

#### Scenario: Handle forfeit failures during deletion
**GIVEN** at least one active match forfeit fails  
**WHEN** the forfeit operation completes with an error  
**THEN** the system SHALL log the failure  
**AND** the deletion process SHALL continue (not block on match forfeit errors)  
**AND** the failed match data SHALL remain in Firestore (deletion does not backfill match cleanup)

#### Scenario: Deletion succeeds with no active matches
**GIVEN** user "Player123" has no active matches  
**WHEN** the user confirms deletion  
**THEN** the forfeit step SHALL be skipped  
**AND** the system SHALL proceed directly to profile deletion

### Requirement: Delete User Profile From Firestore
When all forfeit operations complete (or are skipped), the system SHALL delete the user's profile document entirely from Firestore, including all statistics and profile information.

**Rationale:** Ensure the user's data is permanently removed from the backend; do not retain historical data tied to the user's identity.

**Cross-reference:** Deletes the user document from the Firestore "users" collection using the username-derived document ID.

#### Scenario: User profile is deleted from Firestore
**GIVEN** user "Player123" has confirmed deletion  
**AND** all matches have been forfeited (or none existed)  
**WHEN** the profile deletion operation executes  
**THEN** the user document SHALL be deleted from the Firestore "users" collection  
**AND** all user statistics, avatar, and profile fields SHALL be permanently removed  
**AND** the user's username SHALL be immediately available for new registrations

#### Scenario: Deletion succeeds despite prior operations
**GIVEN** the account deletion process is in-progress  
**WHEN** the user profile deletion completes  
**THEN** a successful result SHALL be returned  
**AND** downstream steps (session cleanup, navigation) SHALL proceed  
**AND** no rollback SHALL occur for prior steps (match forfeits remain in effect)

### Requirement: Clear Local Session and Sign Out User
After the user profile is deleted from Firestore, the system SHALL clear the local session, sign out the user from Firebase Authentication, and clear the device cache.

**Rationale:** Ensure the user is fully logged out and cannot accidentally re-login with the same credentials while Firestore cleanup is in-progress.

**Cross-reference:** Uses `UserDatabase.sign_out()` and `LocalCache.forget_login()` to clear session and persistent login state.

#### Scenario: Local session is cleared after deletion
**GIVEN** the user profile has been deleted from Firestore  
**WHEN** the session cleanup executes  
**THEN** `UserDatabase.sign_out()` SHALL be called  
**AND** `LocalCache.forget_login()` SHALL be called  
**AND** the `current_user` dictionary SHALL be empty  
**AND** Firebase Auth SHALL be logged out locally

#### Scenario: Device cache is cleared
**GIVEN** the user had saved login credentials in LocalCache  
**WHEN** `LocalCache.forget_login()` executes  
**THEN** the `remembered_login` cache entry SHALL be cleared  
**AND** the user cannot be auto-signed-in on next app launch

### Requirement: Prevent Re-Login During Deletion Window
If the user immediately attempts to log in with the same email and password while the deletion operation is in-progress (before Firestore deletion completes), the system SHALL block the login attempt and return an error.

**Rationale:** Prevent race conditions where the user logs back in before their profile is fully deleted, leaving the account in an inconsistent state.

#### Scenario: Login blocked while deletion is in-progress
**GIVEN** user "Player123" initiates account deletion at time T  
**AND** the Firestore deletion operation is not yet complete  
**WHEN** the user attempts to log in with the same credentials before deletion completes  
**THEN** the login request SHALL fail with an appropriate error message  
**AND** the user SHALL NOT be signed in

#### Scenario: Login succeeds after deletion completes
**GIVEN** user "Player123" deleted their account  
**AND** the Firestore profile deletion has fully completed  
**WHEN** the same email and password are used to sign up as a new account  
**THEN** registration SHALL succeed  
**AND** a new account with the same email/username SHALL be created  
**AND** no historical data from the previous account SHALL be associated with the new account

### Requirement: Navigate to Login Screen After Deletion Completes
After the user is signed out and the local session is cleared, the system SHALL navigate to the register/login screen.

**Rationale:** Return the user to the authentication entry point after account deletion; this requires password entry to create a new account and provides a final confirmation that the deletion was successful.

**Cross-reference:** Uses `Utils.navigate_to_scene("register_login_screen")` consistent with post-login navigation patterns.

#### Scenario: Navigation to login screen on deletion success
**GIVEN** the account deletion process has completed successfully  
**WHEN** all deletion steps finish (profile deleted, session cleared)  
**THEN** `Utils.navigate_to_scene("register_login_screen")` SHALL be called  
**AND** the user SHALL see the registration/login screen  
**AND** no account management or main lobby screen SHALL be accessible

#### Scenario: User can register new account from login screen
**GIVEN** the user has just been navigated to the register/login screen after deletion  
**WHEN** the user proceeds through the new account registration flow  
**THEN** the email and username from the deleted account SHALL be available for use  
**AND** the user can create a new account with the same credentials if desired

### Requirement: Display Error Message on Deletion Failure
If any critical step in the deletion process fails (profile deletion, session cleanup, navigation), the system SHALL display an error message to the user and remain on the account management screen.

**Rationale:** Inform the user of unexpected failures and prevent navigation away if the deletion is incomplete.

#### Scenario: Display error when profile deletion fails
**GIVEN** the user has confirmed deletion  
**WHEN** the Firestore profile deletion fails with a network or permission error  
**THEN** an error dialog SHALL be shown  
**AND** the error message SHALL explain that deletion could not be completed  
**AND** the user SHALL remain on the account management screen  
**AND** the user can retry deletion or navigate away

#### Scenario: Session remains valid if critical step fails
**GIVEN** a deletion attempt fails partway through (e.g., Firestore deletion succeeded but session cleanup failed)  
**WHEN** the error occurs  
**THEN** the user's local session state SHALL be preserved  
**AND** the user can either retry deletion or continue using their account  
**AND** no partial state (e.g., logged-out but profile still exists) SHALL be left

### Requirement: Disable Delete Button During Deletion Process
While the deletion operation is in-progress, the Delete Account button SHALL be disabled to prevent multiple concurrent deletion attempts.

**Rationale:** Avoid race conditions and multiple simultaneous deletion requests; provide visual feedback that the operation is in-progress.

#### Scenario: Button disabled during deletion
**GIVEN** the user has pressed "Yes" on the deletion confirmation popup  
**WHEN** the deletion process begins  
**THEN** the Delete Account button SHALL be disabled  
**AND** the button SHALL remain disabled until the process completes or fails

#### Scenario: Button re-enabled on deletion failure
**GIVEN** the deletion process fails and an error is displayed  
**WHEN** the error dialog is shown  
**THEN** the Delete Account button SHALL be re-enabled  
**AND** the user can retry deletion by pressing the button again
