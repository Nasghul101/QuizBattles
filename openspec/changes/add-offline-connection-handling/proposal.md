# Offline Connection Handling - Proposal

## Why

The app currently has no feedback or handling when users lose internet connection. This creates a poor user experience:

- **Home screens**: Users cannot see any indication that connection is lost and may tap buttons expecting results
- **Game startup**: Users can attempt to start new matches that immediately fail without clear error messages
- **Active gameplay**: If a user loses connection mid-match, their answers cannot be submitted, leaving the match in an ambiguous state
- **No recovery path**: Users have no mechanism to retry or reconnect

This change implements graceful offline handling across three distinct scenarios:

1. **Home screens (lobby, socials, challenges)**: Detect offline → show popup → disable game starts → allow cached data viewing
2. **During gameplay (quiz screen / category selection)**: Allow play to continue → cache answers locally → sync on reconnect
3. **Answer submission**: Queue answers for sync → show sync status → retry automatically with exponential backoff

The behavior aligns with mobile-first UX expectations: persistent connectivity is not guaranteed, so the app must work offline and sync when possible.

## What Changes

**New user-facing features:**
- Network status popup showing "No Connection" on Android when connection is lost
- Automatic reconnection attempts with exponential backoff (5s → 10s → 20s → 30s max)
- Disabled game-start buttons on home screens while offline
- Cached question data remains viewable on home screens even when offline
- Full quiz gameplay allowed while offline (questions already loaded, cached locally)
- Automatic answer syncing once connection returns

**New backend capabilities:**
- Network connectivity monitoring service (platform-aware for Android)
- Offline answer queue with local persistence
- Modified match state to track "pending sync" answers
- Modified LiveUpdateService to report connectivity state changes
- Modified main lobby, quiz, and gameplay screens to respond to offline state

**Breaking changes:**
- None. This is purely additive; existing online-only flows remain unchanged.

## Capabilities

### New Capabilities

- `network-connectivity-monitoring`: Detects network state changes and emits signals for offline/online transitions; handles platform-specific Android network API
- `offline-answer-queue`: Stores player answers locally when offline; persists to disk; syncs to Firebase when connection returns
- `connection-status-ui`: Shows network status popup on connection loss; allows user to dismiss and retry
- `offline-gameplay-mode`: Enables quiz screen to run full gameplay while offline (questions pre-loaded, timer active, scoring computed locally)

### Modified Capabilities

- `live-data-updates`: SHALL track connectivity state via LiveUpdateService and emit connection status signals in addition to data change signals
- `main-lobby-screen`: SHALL disable "Play" and game-start buttons when offline (shows cached data but prevents new match creation)
- `quiz-screen-component`: SHALL support offline mode: continue allowing answer input while offline; flag answers for pending sync
- `multiplayer-match-system`: SHALL add `pending_sync_answers` array to match state to store answers submitted while offline

## Impact

**Affected code:**
- `autoload/live_update_service.gd` - Add connection state tracking and emit
- `autoload/user_database.gd` - Add offline answer queue write/read methods
- `scenes/ui/main_lobby_screen.gd` - Disable buttons when offline
- `scenes/ui/lobby_pages/duel_page.gd`, `challenge_page.gd`, `friendly_battle_page.gd` - Disable buttons when offline
- `scenes/ui/quiz_screen.gd` - Add offline answer flag; allow submission while offline
- `scenes/ui/gameplay_screen.gd` - Add offline sync handling; persist pending answers
- **New file**: `autoload/network_status_monitor.gd` - Platform-aware connectivity tracking
- **New file**: `scenes/ui/components/connection_status_popup.tscn` - UI for connection loss notification
- **New file**: `autoload/offline_answer_queue.gd` - Answer persistence and sync logic

**Affected systems:**
- **UserDatabase**: New methods for offline answer persistence
- **LiveUpdateService**: New connection state signals
- **Main Lobby & Game Screens**: New visibility logic based on connection state
- **Answer submission flow**: New answer queueing and retry logic

**Dependencies:**
- Requires Godot's built-in network API (`IP.get_local_addresses()`, system connectivity checks)
- Android-specific: GodotFirebase's connection error reporting for detailed failure detection
- No new external dependencies

**Testing strategy:**
- Simulate offline via airplane mode toggle on Android device
- Verify home screens disable appropriately and show cached data
- Verify quiz can run offline; answers persist
- Verify automatic sync occurs and shows in UI
- Integration test: start match online → go offline mid-match → continue playing → reconnect → answers sync
