## Why

Loading screens are essential for mobile games. The game currently has slow startup because session restoration and initial data loading happen before any UI is displayed. By introducing a dedicated title screen as the main entry point, we can show loading progress immediately, improve perceived performance, and ensure players only navigate to the main lobby once everything is ready. This also prevents unauthorized access to the main lobby by properly gating the navigation flow.

## What Changes

- **New main scene**: Replace current main scene with a title screen (texture + progress bar)
- **Loading progress display**: Progress bar updates as the app initializes and loads data
- **Auth check on startup**: Title screen verifies login status and navigates accordingly:
  - If player is already logged in → navigate to main lobby screen
  - If player is not logged in → navigate to register/login screen
- **Navigation guard**: Only navigate once everything is fully loaded
- **Remove back button**: Register/login screen no longer has a back button to prevent unauthorized access to the lobby
- **Navigation flow protection**: Players cannot directly access main lobby without being authenticated

## Capabilities

### New Capabilities
- `title-screen-loading`: Title screen component that displays texture and progress bar, monitors app initialization, and tracks loading progress as session restoration and data fetching occur.
- `startup-auth-flow`: Startup authentication and navigation flow that checks login status on app launch, automatically navigates to appropriate screen (main lobby if logged in, register/login if not), and ensures all data is loaded before navigation.

### Modified Capabilities
- `register-login-screen`: Requires removal of back-button navigation to prevent unauthorized access to lobby screen; reinforces that register/login screen is the entry point for unauthenticated users.

## Impact

- **Startup flow**: Changed from direct main lobby entry to title screen entry with auth check
- **User experience**: Improved perceived performance with visible loading progress
- **Security**: Prevents direct access to main lobby without authentication
- **Navigation architecture**: New routing layer for auth-checked startup flow
- **Affected screens**: Title screen (new), register/login screen (modified), main lobby screen and its pages (initial UI loading before reveal)
