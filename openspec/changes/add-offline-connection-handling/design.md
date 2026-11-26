# Offline Connection Handling - Design

## Context

Currently, the app has no network status monitoring or offline fallbacks. The `LiveUpdateService` polls Firestore periodically but logs errors to console only. When network fails, users experience silent failures on home screens and cannot answer questions if connection drops mid-match.

The existing architecture already has:
- **LocalCache** for persistent device settings (encrypted file storage)
- **LocalUserDatabase** JSON-based local match storage and question caching
- **LiveUpdateService** with exponential backoff on failures (up to 30s max)
- **Firebase-backed UserDatabase** that always requires network (no offline fallbacks)
- **Scene-based UI** with separate screens for home/lobby, gameplay, and results

This design builds on these patterns to add graceful offline support across three scenarios: home screen awareness, gameplay continuation, and answer syncing on reconnection.

## Goals / Non-Goals

**Goals:**
- Detect and display network status changes to users on Android devices
- Allow home screens to show cached data while preventing game-start actions offline
- Enable full quiz gameplay to continue when connection drops mid-match
- Queue answers locally during offline play and sync automatically when connection returns
- Provide user-visible sync status and manual retry controls
- Persist all offline state across app restarts

**Non-Goals:**
- Support iOS network detection (Android is primary; iOS will use basic IP address check)
- Pre-sync answers before showing results (answers sync in background, results show locally)
- Support two-player async reconnection flows (each player syncs independently; async is built-in)
- Modify Cloud Functions or backend logic (backend already supports queued answer apply)
- Change Firebase emulator mode (separate blocker per pre-release report)

## Decisions

### Decision 1: Separate Network Monitor Service (vs. integrating into LiveUpdateService)

**Chosen:** Create independent `NetworkStatusMonitor` autoload service

**Rationale:**
- **Concerns:** LiveUpdateService is for data-change polling; network connectivity is infrastructure-level
- **Separation of concerns:** Network detection should be reusable by any system, not tied to Firestore polling
- **Decoupling:** UI systems (quiz screen, main lobby) can subscribe to connectivity directly without depending on LiveUpdateService's polling strategy
- **Testing:** Network state can be tested independently of data sync logic

**Alternatives considered:**
- Integrate into LiveUpdateService: Would conflate two concerns and tightly couple UX to polling logic
- Integrate into UserDatabase: Would make data layer responsible for infrastructure state

### Decision 2: Answer Queue Mechanism (vs. direct syncing on each answer)

**Chosen:** Dedicated `OfflineAnswerQueue` autoload that batches answers and syncs with retry logic

**Rationale:**
- **Efficiency:** Batching reduces Firebase transaction count and network overhead
- **Persistence:** Answers survive app crash/restart with local disk storage (consistent with LocalCache)
- **Retry strategy:** Exponential backoff (2s → 4s → 8s → 30s max) reduces network load during outages
- **Status tracking:** Users see sync progress; can manually retry via UI
- **Decoupling:** Quiz screen doesn't need to handle sync logic; just calls queue API

**Alternatives considered:**
- Sync each answer immediately on submit: Would block quiz on network calls; poor UX if network is slow
- Sync on-demand only (no automatic retry): Users would forget to retry; answers could be lost

### Decision 3: Persistent Queue Storage (vs. memory-only queue)

**Chosen:** Encrypt and persist queue to disk using Godot's encrypted file API (consistent with LocalCache)

**Rationale:**
- **Data loss prevention:** Offline answers survive app crash before sync
- **Consistency:** Matches LocalCache pattern already established in the project
- **Security:** Encryption protects sensitive answer data at rest
- **Recovery:** App can resume sync after restart

**Alternatives considered:**
- Memory-only queue: Would lose answers if app crashes; unacceptable for offline gameplay
- Unencrypted file storage: Security risk; inconsistent with LocalCache

### Decision 4: Quiz Screen Offline Gameplay (vs. disabling quiz when offline)

**Chosen:** Allow full quiz play while offline; flag answers for sync, don't block progression

**Rationale:**
- **User value:** Core gameplay works offline; major improvement to experience
- **Consistency:** Questions are pre-loaded; no network needed for display or timing
- **Answer marking:** "submitted_offline" flag allows backend to handle these answers correctly
- **Feasible:** No spec changes needed; just enables existing local scoring

**Alternatives considered:**
- Block quiz entry if offline: Poor UX; defeats purpose of local caching
- Show warning but allow play: Causes confusion; user doesn't know if answers will sync

### Decision 5: Home Screen Button Disabling (vs. error dialog on tap)

**Chosen:** Disable game-start buttons when offline; show cached data as read-only

**Rationale:**
- **Clarity:** Disabled state immediately signals "you can't do this right now"
- **User expectation:** Mobile apps show disabled state for unavailable actions
- **Prevention:** Avoids error dialogs on every tap attempt
- **Value:** Cached notifications, matches, and profiles remain readable offline

**Alternatives considered:**
- Show error dialog on tap: Requires user to dismiss dialog each tap; frustrating UX
- Hide buttons entirely: Confusing; looks like UI is broken

### Decision 6: Automatic Popup Dismissal on Reconnection (vs. manual close)

**Chosen:** Connection status popup hides automatically when connection is restored

**Rationale:**
- **User flow:** Connection restored = no need to show status popup; get back to gameplay
- **Non-intrusive:** Doesn't require another tap to dismiss
- **Consistency:** Matches mobile UI patterns (toasts, status notifications)

**Alternatives considered:**
- Require manual close: Extra friction; keeps popup visible while playing
- Show permanent status bar: Takes screen space; less flexible for different screens

### Decision 7: Answer Sync Timing (vs. immediate manual sync only)

**Chosen:** Automatic sync on reconnection + manual retry button

**Rationale:**
- **User convenience:** Answers sync without user action
- **Transparency:** Manual retry available if auto-sync stalls or if user wants to force attempt
- **Backoff strategy:** Exponential backoff prevents network hammering during outages
- **Status visibility:** Popup shows sync progress

**Alternatives considered:**
- Manual sync only: User must remember to retry; could forget and lose answers
- Immediate sync (no retry): Silent failures would be invisible

## Risks / Trade-offs

| Risk | Impact | Mitigation |
|------|--------|-----------|
| **Android network API unavailability** | NetworkStatusMonitor falls back to IP address check, which is less reliable on some Android versions | Provide fallback using `IP.get_local_addresses()`; document Android 6+ requirement for best results; test on real devices |
| **Answer sync takes too long** | Player exits app before sync completes; answers aren't uploaded | Persist queue to disk; resume sync on app restart; show UI feedback so user knows to stay online |
| **Sync fails due to backend error** | Answers queued locally but backend can't apply them | Manual retry button available; exponential backoff prevents spam; could add manual "sync all" button in settings |
| **User dismisses connection popup** | Doesn't know sync is happening in background | Show sync status updates in popup; re-show popup if sync fails significantly |
| **Quiz screen shows wrong local results during desync** | Player doesn't see opponent's answers; sees incorrect round score | Results shown are locally-computed; spec acknowledges this; sync fills in reality on reconnection |
| **Backoff interval increases too slowly during outages** | Excessive network retries during extended outages | 30s max backoff is aggressive enough; resets on success; acceptable for mobile scenarios |

## Conditional Sections

### Design optional? Design IS required because:
- Cross-cutting change (affects NetworkStatusMonitor, OfflineAnswerQueue, LiveUpdateService, main lobby, quiz screen, gameplay screen)
- New architectural pattern (offline-first answer queueing with async syncing)
- Data model changes (match state includes pending_sync_answers array)
- Security implications (encrypted queue storage, auth per-answer)
- Complexity warrants pre-implementation walkthrough

### Open Questions

None. The spec requirements are clear enough to begin implementation without ambiguity.
