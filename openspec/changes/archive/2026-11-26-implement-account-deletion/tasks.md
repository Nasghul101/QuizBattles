# Implementation Tasks: Account Deletion

## 1. UserDatabase Implementation

- [x] 1.1 Implement `delete_account()` async method in UserDatabase that returns `{ok: bool, data: null, status: "", message: ""}`. Verify the method signature matches the existing error-response pattern used by other UserDatabase methods.

- [x] 1.2 Implement the forfeit-all-matches step: Call `get_active_matches_for_player(current_user.username)` to retrieve active matches, then call `forfeit_match(match_id)` for each. Log failures but do not block on errors. Verify by unit test that the method continues even if one forfeit fails.

- [x] 1.3 Implement the Firestore deletion step: Call `_fs_delete("users", doc_id)` to delete the user document. Use the username-derived document ID (via `_doc_id()`). Return error immediately if deletion fails. Verify by unit test that the method returns an error on Firestore deletion failure.

- [x] 1.4 Implement the session cleanup step: Call `sign_out()` and `LocalCache.forget_login()` to clear the local session and persistent login state. Verify by unit test that `current_user` is empty and Firebase Auth is logged out after this step.

- [x] 1.5 Implement the navigation step: Call `Utils.navigate_to_scene("register_login_screen")` after successful deletion. Verify by integration test that the user is navigated to the register/login screen on success.

- [x] 1.6 Implement error handling: If Firestore deletion fails, return error and do NOT proceed to sign-out or navigation. Verify by unit test that the method stops and returns error on critical failure.

- [x] 1.7 Implement friendship deletion step: Before profile deletion, query all friendship documents where the user is a participant (friendships with username in either user_a or user_b field), then delete all matching friendship documents. Log failures but do not block on errors. Verify that friendships are cleaned up when account is deleted.

## 2. Account Management Screen UI

- [x] 2.1 Add a "Delete Account" button to the account_management_screen.tscn scene (add to the UI layout below the existing buttons). Assign the button an internal name (e.g., `%DeleteAccountButton`) for easy reference.

- [x] 2.2 Add a signal handler `_on_delete_account_button_pressed()` that sets the `current_yes_no_popup_state` to `YesNoPopupState.DELETE_ACCOUNT_CONFIRM` and displays the confirmation popup with the message "OPTIONS_POPUP_DELETE_ACCOUNT_CONFIRM". Verify the popup appears with the correct message.

- [x] 2.3 Extend the `_on_yes_no_popup_yes_pressed()` match statement to handle the `DELETE_ACCOUNT_CONFIRM` state: Call `UserDatabase.delete_account()`, disable the delete button, and show a progress indicator. Verify the delete button is disabled during the operation.

- [x] 2.4 Add error handling in `_on_yes_no_popup_yes_pressed()`: If `delete_account()` returns `ok: false`, display an error dialog with the error message, re-enable the delete button, and remain on the account management screen. Verify error dialog displays and button is re-enabled on error.

- [x] 2.5 Add success handling: If `delete_account()` returns `ok: true`, close the popup and do nothing (UserDatabase handles navigation). Verify that the popup closes on successful deletion and the scene is not manually navigated.

## 3. Localization Strings

- [x] 3.1 Ensure the localization file `localization/ui_translations.csv` includes the key `OPTIONS_POPUP_DELETE_ACCOUNT_CONFIRM` with translations for all supported locales (en, de, zh_TW). The message should warn that deletion is permanent and irreversible. Verify the translation exists for all three locales.

## 4. Code Quality & Documentation

- [x] 4.1 Add documentation comment to `UserDatabase.delete_account()` using GDScript doc comment style (`##`). Document parameters, return type, and the multi-step workflow. Verify comments are present and follow the project's documentation conventions.

- [x] 4.2 Update the Account Management Screen script to include UID embedding on the first line if it was created outside the editor (should be automatic in Godot 4.4+ but verify). Verify `# uid://...` comment is present on line 1.

- [x] 4.3 Run GDScript linter (if configured) on modified files to ensure style compliance. Fix any style violations. Verify linting passes.

## 5. Manual Testing

### Prerequisite
- [x] 5.1 Set up test account with active matches in Firebase emulator or staging environment before testing. Document account credentials used.

### UserDatabase.delete_account() Function
- [x] 5.2 Test `UserDatabase.delete_account()` returns `{ok: true}` when user has active matches. Verify all matches are forfeited and profile is deleted from Firestore.

- [x] 5.3 Test `UserDatabase.delete_account()` returns `{ok: true}` when user has no active matches. Verify profile is deleted from Firestore without error.

- [x] 5.4 Test `UserDatabase.delete_account()` returns `{ok: false}` with error message when Firestore deletion fails. Verify error message is returned and navigation does NOT occur.

- [x] 5.5 Test `UserDatabase.delete_account()` clears `current_user` dictionary after successful deletion. Verify `UserDatabase.get_current_user()` returns empty dictionary.

- [x] 5.6 Test `UserDatabase.delete_account()` clears `LocalCache.remembered_login` after successful deletion. Verify cached credentials are removed.

### Account Management Screen UI
- [x] 5.7 Test Delete Account button is visible and clickable on account management screen. Press button and verify confirmation popup appears with correct message.

- [x] 5.8 Test confirmation popup No button: Press No, verify popup closes and user remains on account management screen. Verify account is NOT deleted.

- [x] 5.9 Test confirmation popup Yes button with active matches: Press Yes, verify delete button disables immediately, verify deletion proceeds, verify navigation to register/login screen occurs.

- [x] 5.10 Test Delete Account button is re-enabled after failure: Simulate Firestore error, press Yes, verify error dialog appears, verify delete button is re-enabled, verify user remains on account management screen.

- [x] 5.11 Test error dialog displays helpful message: Verify error message explains why deletion failed and suggests retry.

### Navigation & Session
- [x] 5.12 Test navigation to register/login screen after successful deletion. Verify user is on register/login screen and cannot access account management or main lobby without logging in.

- [x] 5.13 Test user can register new account with same email/username after deletion. Verify new account is created successfully and is not linked to old account data.

### Regression Testing
- [x] 5.14 Test existing account management screen features still work: statistics display, language options, log off button. Verify no functionality is broken.

- [x] 5.15 Test yes_no_popup with REVERT_CHANGES_CONFIRM state still works correctly. Verify revert changes functionality is unaffected.

### Friendship Deletion Testing
- [x] 5.16 Test all friendships are deleted when account is removed. Verify deleted user no longer appears in other players' friend lists.

- [x] 5.17 Test friendship deletion happens before profile deletion. Create friendships, delete account, verify friendships are gone from Firestore.
