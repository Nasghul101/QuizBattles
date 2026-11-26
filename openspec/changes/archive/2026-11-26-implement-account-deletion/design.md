# Account Deletion Design

## Context

The account management screen currently allows users to view their statistics and log off. See proposal.md for the motivation to add permanent account deletion.

**Current Architecture:**
- Account management screen is a scene-based UI component that calls `UserDatabase` methods
- `UserDatabase` is an autoload that provides async methods returning `{ok: bool, data: Variant, ...}` responses
- Active matches are stored in Firestore and managed via `get_active_matches_for_player()`
- Match forfeiture uses the `FORFEIT_MATCH_FUNCTION` cloud function (existing mechanism)
- Sign-out is handled via `UserDatabase.sign_out()` which clears `current_user`, logs out Firebase Auth, and clears the session
- LocalCache manages persistent login state via `forget_login()`

**Constraints:**
- Must use existing `FORFEIT_MATCH_FUNCTION` for match handling (do not create a new cloud function)
- Must prevent race conditions where the user logs back in before Firestore deletion completes
- Must navigate to register/login screen after deletion (password-protected entry point)
- Mobile-first: errors and progress must be clear to touch users
- GDScript UID embedding required for new `.gd` files (first-line `# uid://...` comment)

## Goals / Non-Goals

**Goals:**
- Provide a safe, confirmable way to permanently delete an account and all associated data
- Handle active matches gracefully by forfeiting them (notify opponents)
- Ensure the email/username becomes immediately available for new registration
- Prevent accidental re-login during the deletion window
- Display clear error messages if deletion fails and allow retry
- Disable the delete button during the operation to prevent concurrent attempts

**Non-Goals:**
- Do not implement a grace period or recovery mechanism
- Do not create new cloud functions; reuse existing forfeit logic
- Do not modify the register/login screen (it already handles new account creation)
- Do not add email notification to opponents (match forfeit already sends notifications)

## Decisions

### Decision 1: Implement `delete_account()` method in UserDatabase

**Choice:** Add a new async method `delete_account() -> Dictionary` that orchestrates the full deletion workflow within UserDatabase.

**Rationale:** Centralizes the multi-step deletion process in the data layer where other async operations live. The method handles forfeits, Firestore deletion, session cleanup, and navigation—keeping the UI layer simple.

**Alternatives Considered:**
1. **Implement full logic in account_management_screen.gd** — Would violate separation of concerns; the UI layer should not orchestrate complex async data operations.
2. **Create a separate deletion service** — Unnecessary; UserDatabase already manages user lifecycle and is the right place for this.

**Implementation Approach:**
- Method signature: `async func delete_account() -> Dictionary` returns `{ok: bool, data: null, status: "", message: ""}`
- Steps (order is critical - all Firestore operations must complete before Auth deletion):
  1. Get current user's active matches via `get_active_matches_for_player()`
  2. For each match, call `forfeit_match(match_id)` and log failures (non-blocking)
  3. Query and delete all friendship documents where the user is a participant (non-blocking on errors)
  4. Delete the username claim document from Firestore via `_fs_delete("usernames", doc_id)` (critical step - happens before user deletion)
  5. Delete the user document from Firestore via `_fs_delete("users", doc_id)` (critical step - happens before Auth deletion)
  6. Delete the Firebase Auth account via `Firebase.Auth.delete_user_account()` (must happen AFTER all Firestore deletions)
  7. Call `sign_out()` to clear local session
  8. Call `LocalCache.forget_session()` to clear cached credentials
  9. Call `Utils.navigate_to_scene("register_login_screen")` to navigate away
- If the username claim deletion fails (Step 4), return failure immediately without proceeding to later steps
- If the user document deletion fails (Step 5), return failure immediately without proceeding to later steps
- **Critical ordering**: Both Firestore deletions (username claim, then user document) must complete with valid auth credentials BEFORE Firebase Auth account is deleted. This prevents "No encrypted auth file exists" errors.

### Decision 2: Race Condition Protection via Firestore Security Rules

**Choice:** Implement client-side validation in the register/login flow AND rely on backend Firestore security rules to prevent document recreation during deletion.

**Rationale:** A race condition where the user logs back in while deletion is in-progress is primarily a backend concern. By ensuring Firestore rules prevent re-creating a user document with the same username during deletion, we avoid inconsistent state. The local navigation to register_login_screen prevents immediate re-authentication on the client.

**Alternatives Considered:**
1. **Implement a temporary lock/blocklist in Firestore** — Adds complexity; security rules can achieve this without extra data structures.
2. **Handle only on the client** — Insufficient; a determined user could call the registration endpoint directly via API.
3. **Soft-delete (mark as inactive)** — Against the user's request for complete deletion; they want the email/username reusable immediately.

**Implementation Approach:**
- No code change needed in this codebase; assume Firestore security rules are updated to block user document creation if deletion is in-progress
- Client-side: Navigate to register_login_screen immediately after deletion begins, before Firestore deletion completes (this gives the user time to close the app or be distracted, reducing race condition likelihood)
- Document this as a backend responsibility in code comments

### Decision 3: Error Handling Strategy

**Choice:** If any critical step fails (Firestore deletion), stop and return an error. Display the error to the user but do NOT roll back already-completed steps (e.g., forfeited matches remain forfeited).

**Rationale:** Match forfeits should not be undone if deletion fails; they represent game-state changes that affect opponents. The user can retry deletion, and partial completion is preferable to leaving the system in an inconsistent rollback state.

**Alternatives Considered:**
1. **Rollback on failure** — Overly complex; rolling back match forfeits (reversing cloud function calls) is error-prone.
2. **Silently continue despite failures** — Leaves the account partially deleted with no user awareness.

**Implementation Approach:**
- If forfeit fails: log warning, continue
- If Firestore deletion fails: return error immediately, do not proceed to sign-out
- If sign-out fails: return error but allow UI to navigate away (session will be cleared on next app restart)
- UI displays error message and re-enables the delete button for retry

### Decision 4: UI State Management via Enum

**Choice:** Reuse the existing `YesNoPopupState` enum pattern already used for revert-changes confirmation.

**Rationale:** The account management screen already has a similar pattern for handling two different confirmation popups (revert changes and delete account). Using the same enum approach keeps code consistent and reduces mental load.

**Implementation Approach:**
- Extend the enum: `DELETE_ACCOUNT_CONFIRM` (already added in earlier work)
- In `_on_delete_account_button_pressed()`: set state and show popup
- In `_on_yes_no_popup_yes_pressed()`: check state and dispatch to `_handle_delete_account_yes()`
- Disable delete button during async operation, re-enable on error

## Risks / Trade-offs

| Risk | Mitigation |
|------|-----------|
| **Race Condition During Deletion Window** | Backend Firestore rules prevent document recreation. Local navigation to login screen reduces likelihood. Document as backend responsibility. |
| **Network Failure Mid-Deletion** | Method returns error on critical failures. User can retry or navigate away. Session remains valid if Firestore deletion fails but sign-out succeeds. |
| **User Data Lost if Forfeit Fails** | Acceptable—match forfeit failure doesn't delete the account. User can retry. Historical match data remains for opponent. |
| **Email/Username Still Owned by Old Account Briefly** | Minimal window due to Firestore consistency. If backend rules are correct, re-registration will fail during this window, returning an error to the user. |
| **Firebase Cost** | Deletion is a Firestore write operation (delete document). Cost is negligible; similar to other account operations. |
| **Auth Credentials Invalidation** | Critical: Firebase Auth account must be deleted AFTER all Firestore operations complete. If Auth is deleted first, subsequent Firestore operations will fail due to invalid credentials. The implementation ensures this by: (1) deleting user Firestore document first, (2) attempting to delete username claim with error logging but non-blocking, (3) only then deleting Firebase Auth account. |

## Open Questions

None. All decisions are scoped within the specs and can be implemented without further clarification.
