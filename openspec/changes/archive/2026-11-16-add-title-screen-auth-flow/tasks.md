## 1. Title Screen Script Implementation

- [x] 1.1 Create `title_screen.gd` with progress tracking: Define progress stages (25% restore, 50% auth check, 75% baseline data, 100% ready) and implement `_update_progress()` function. Verify progress values update as expected in the debug output.

- [x] 1.2 Implement session restoration wait: Call `await LocalCache.session_restore_finished` in title_screen.gd and update progress to 25%. Verify the signal is received by adding a print statement.

- [x] 1.3 Implement auth status check: After session restore, check `UserDatabase.is_signed_in()` and update progress to 50%. Verify the check works for both logged-in and logged-out states.

- [x] 1.4 Implement data loading wait for signed-in users: If signed in, wait for `LiveUpdateService.baseline_data_ready` and update progress to 75%. Verify the signal is received by adding a print statement.

- [x] 1.5 Implement navigation logic: Route to `main_lobby_screen` if signed in, or `register_login_screen` if not. Update progress to 100% before navigating. Verify navigation occurs using TransitionManager. Test both paths manually.

- [x] 1.6 Disable user interaction during loading: Ensure the title screen has no interactive buttons or UI elements; disable any tappable nodes during initialization. Verify no crashes occur if user taps the screen.

## 2. Register/Login Screen Modifications

- [x] 2.1 Remove back button from `register_login_screen.tscn`: Delete or hide the back-button UI node. Verify the scene tree no longer contains a back button.

- [x] 2.2 Remove back button navigation from `register_login_screen.gd`: Remove `_on_back_button_pressed()` function and any signal connections to back buttons. Verify the script compiles without errors and the back button handler is gone.

- [x] 2.3 Add UID comment to updated script files: Ensure `title_screen.gd` and modified `register_login_screen.gd` have `# uid://...` as the first line. Verify Godot does not log UID warnings when opening the scenes.

## 3. Project Configuration

- [x] 3.1 Update main scene in project.godot: Change `run/main_scene` from current value to `title_screen.tscn` (uid reference). Verify the project file is updated and Godot recognizes the new main scene.

## 4. Integration Testing

- [x] 4.1 Test startup flow for logged-in user: Run the game while a valid session exists (e.g., run with Firebase emulator and a test user already logged in). Verify title screen appears, progress bar fills, and user is navigated to main_lobby_screen. Verify friends and matches appear in the lobby without needing to navigate away and back.

- [x] 4.2 Test startup flow for logged-out user: Clear the session (e.g., delete user://user.auth or use a fresh device/emulator). Run the game. Verify title screen appears, progress bar fills, and user is navigated to register_login_screen. Verify no back button is visible.

- [x] 4.3 Test cannot bypass auth: Attempt to manually navigate from register_login_screen to main_lobby_screen (e.g., via custom code or Godot debugger). Verify that direct navigation does not work or UserDatabase.is_signed_in() returns false. Verify the main lobby logic respects auth state.

- [x] 4.4 Test progress bar visual updates: Run the game and observe the progress bar on screen. Verify it moves smoothly from 0% towards 50%, then towards 65%, 75%, 90%, and 100% as initialization milestones complete. Verify progress updates are smooth and not jerky.

- [x] 4.5 Test preloaded lobby: Start with a signed-in account and verify the selected page name, match cards, friends, and notification indicator are already displayed when the title screen fades away. Verify the lobby cannot be interacted with while the title screen is visible.

## 5. Verification & Documentation

- [x] 5.1 Verify no console errors on clean startup: Run the game in debug mode and check the output console for errors or warnings related to title screen or auth flow. Fix any errors and re-run until clean.

- [x] 5.2 Update commit message: When committing these changes, include a reference to the change name (`add-title-screen-auth-flow`) and a summary of what was implemented.
