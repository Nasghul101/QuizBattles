## Context

See **proposal.md - Why** for motivation and problem statement.

**Current state**: The game's main scene is `main_lobby_screen`, which requires `UserDatabase` to be initialized and authenticated. Session restoration and data loading happen asynchronously in autoloads, creating a race condition: UI renders before data arrives, showing empty friends/matches lists. Players must navigate away and back for data to appear.

**Key autoloads and startup sequence**:
- `Firebase`: Firebase plugin initialization
- `UserDatabase`: Provides auth, user data, and match queries; contains `current_user` (empty if not signed in)
- `LocalCache`: Handles session restoration, emits `session_restore_finished` signal when done
- `LiveUpdateService`: Polls for friends, matches, notifications; emits `baseline_data_ready` signal when first poll completes
- `TransitionManager`: Handles scene navigation

**Startup constraint**: `LocalCache` must run after `UserDatabase` in the autoload order so session restoration can authenticate through Firebase.

## Goals

- Display loading progress immediately on app launch
- Ensure all data (session, auth, friends, matches) loads before UI displays real content
- Enforce authentication: unauthenticated users cannot reach the main lobby
- Navigate exactly once to the correct screen based on login status

## Non-Goals

- Splash screens, branding, or animated logo displays (dev can add those to the texture)
- Progress accuracy tracking (approximate progress is acceptable)
- Timeout or retry logic for failed initialization (errors should bubble up)
- Custom progress calculation per initialization task (simple linear progress is acceptable)

## Decisions

### 1. Title screen as new main scene
**Decision**: Make `title_screen.tscn` the project's main scene (configured in `project.godot`), replacing `main_lobby_screen`.

**Rationale**: 
- Provides a consistent entry point before any auth checks
- Allows progress display to start immediately
- Prevents race conditions by controlling navigation timing

**Alternative considered**: Keep main lobby as main scene and add a startup check inside it → creates timing issues if the check runs before data loads; harder to display progress while waiting.

### 2. Title screen script manages startup flow
**Decision**: Create a `title_screen.gd` script that:
- Waits for `LocalCache.session_restore_finished`
- Checks `UserDatabase.is_signed_in()` and `UserDatabase.current_user`
- Waits for `LiveUpdateService.baseline_data_ready` if signed in (to ensure data loads before showing lobby)
- Builds the signed-in lobby behind the title screen and waits for its initial page, match, friend, and notification UI to finish loading
- Navigates via `TransitionManager` to either `main_lobby_screen` or `register_login_screen`
- Updates the progress bar as each step completes

**Rationale**:
- Centralizes startup logic in one place
- Reuses existing autoload signals for synchronization
- Leverages `TransitionManager` for consistent navigation
- Allows granular progress updates without modifying core services

**Alternative considered**: Add startup logic to `LiveUpdateService` or a new autoload → spreads responsibility, harder to test, less clear control flow.

### 3. Progress bar approximation
**Decision**: Progress starts at 0% and moves smoothly towards 50% while startup runs. The target then advances as milestones complete:
- 65% when session restoration finishes
- 75% when auth status is determined
- 90% when baseline data is ready, or not required for a signed-out player
- 100% when initialization and any required lobby UI loading are complete

The bar moves smoothly towards its current target. Navigation waits for the bar to reach 100%, but initialization itself is not delayed by the animation.

**Rationale**:
- Simple implementation without complex task tracking
- Gives user feedback without needing per-task instrumentation
- Acceptable for a loading screen (exact accuracy not critical)

**Alternative considered**: Track individual initialization tasks → requires modifying multiple autoloads, more fragile, excessive complexity.

### 4. Register/login screen back button removal
**Decision**: Remove the back-button UI element from `register_login_screen.tscn` and update the script to not include back navigation.

**Rationale**:
- Enforces authentication gate: players cannot bypass login to reach the lobby
- Aligns with startup flow where unauthenticated users have only one path: register/login
- Simplifies the screen's responsibility

**Alternative considered**: Keep back button but gate it with an auth check → less clear to the player, creates ambiguity about what the button should do.

### 5. Non-interactive loading state
**Decision**: During loading, the title screen's UI elements (progress bar) are visible but non-interactive; no buttons or tappable areas are presented.

**Rationale**:
- Prevents accidental taps or interactions during async operations
- Clearly communicates that the app is initializing
- Reduces error states (no "I logged out while loading" race conditions)

## Risks / Trade-offs

| Risk | Mitigation |
|------|-----------|
| **Session restoration is slow** → App feels stuck on title screen | This is unavoidable; poor network or slow device startup causes delays. Progress bar communicates that the app is working. Acceptable trade-off. |
| **LiveUpdateService baseline poll fails** → Signed-in user sees no data in lobby | Already fixed in `add-random-opponent-matchmaking` change; main lobby pages now wait for `LiveUpdateService.baseline_data_ready`. No additional action needed here. |
| **Flashing between screens** → Jarring UX if navigation happens too fast | Acceptable; modern apps do this. If desired, dev can add a slight delay in title_screen.gd before calling `TransitionManager.change_scene()`. |
| **Progress bar reaches 100% but navigation stalls** → User sees "done" but app still initializing | title_screen.gd waits for all signals before showing 100%; navigation happens immediately after. If a subsequent step fails, the error will be logged. Acceptable. |
| **LocalCache or UserDatabase throw an error during startup** → App crashes instead of showing error gracefully | title_screen.gd should catch exceptions in each wait and either retry, log, or show error UI. Implementation detail; not a spec-level change. |

## Migration Plan

### Deployment steps:
1. Add `title_screen.gd` script to handle startup flow and progress updates
2. Update `project.godot` main scene to point to `title_screen.tscn`
3. Remove back-button navigation from `register_login_screen.gd`
4. Update `register_login_screen.tscn` to remove back-button UI element
5. Test startup flow in three scenarios: (a) logged-in user, (b) first-time user, (c) session expired

### Rollback strategy:
- Revert `project.godot` main scene to `main_lobby_screen`
- Remove or disable title_screen.gd
- Restore back button to register/login screen

## Open Questions

None. The proposal and specs are clear; implementation can proceed.
