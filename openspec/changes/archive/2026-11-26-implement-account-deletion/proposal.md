# Account Deletion Implementation

## Why

Users need the ability to completely remove their account from the system. This includes deleting all profile data, statistics, and permanently forfeiting any active matches. Account deletion is a critical privacy and data-management feature for user autonomy and GDPR compliance.

## What Changes

- **Account Management Screen**: Add a "Delete Account" button that triggers a confirmation dialog
- **Account Deletion Flow**: Implement backend-coordinated deletion that:
  - Forfeits all active matches (using existing `FORFEIT_MATCH_FUNCTION`)
  - Deletes the user's profile document entirely from Firestore
  - Clears the local session and signs out the user
  - Navigates to register/login screen for password-entry protection
- **Email/Username Reusability**: After deletion completes, the email and username are immediately available for new registrations
- **Race Condition Protection**: Prevent users from logging in with the same credentials while deletion is in-progress by temporarily blocking re-authentication until the deletion operation completes
- **No Reversibility**: Account deletion is permanent and immediate—no grace period or recovery mechanism

## Capabilities

### New Capabilities
- `account-deletion`: Defines the account deletion workflow, including UI interaction, match forfeit coordination, Firestore cleanup, and session termination

### Modified Capabilities
- `account-management-screen`: Extends the existing account management screen to include the account deletion confirmation interaction and button state

## Impact

**Affected Systems:**
- **UI Layer**: Account Management Screen adds delete button and confirmation popup
- **Data Layer**: UserDatabase exposes a new async deletion method that coordinates with Firestore and Cloud Functions
- **Backend**: Leverages existing `FORFEIT_MATCH_FUNCTION` to handle match forfeiture; relies on Firestore deletion for profile cleanup
- **Session Management**: LocalCache and Firebase Auth state must be cleared after successful deletion
- **Navigation**: Transition to register/login screen to enforce password re-entry before any new account creation

**Breaking Changes:** None—this is a new feature that does not modify existing APIs or behavior.

**Testing:** Requires both unit tests (UserDatabase deletion method) and integration tests (full workflow with active matches).
