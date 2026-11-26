# Offline Connection Handling - Tasks

## 1. NetworkStatusMonitor Service Setup

- [ ] 1.1 Create `autoload/network_status_monitor.gd` with service stub and register as autoload in `project.godot`. Verify the service loads without errors on app start.

- [ ] 1.2 Implement `connection_state_changed(is_connected: bool)` signal and `is_connected: bool` property in NetworkStatusMonitor. Verify property can be read and signal exists.

- [ ] 1.3 Implement basic connectivity check using `IP.get_local_addresses()` and return true if any addresses exist (not empty). Verify function returns bool.

- [ ] 1.4 Implement 3-second polling timer that checks connectivity and emits `connection_state_changed` only when state changes (not on every poll). Verify timer is created and scheduled on `_ready()`.

- [ ] 1.5 Implement `_notification(NOTIFICATION_APPLICATION_FOCUS_OUT/IN)` to pause polling when app loses focus and resume with immediate check on focus gain. Verify timer pauses and resumes via test or manual focus toggle on device.

- [ ] 1.6 Add initial connectivity check on `_ready()` to establish baseline; do NOT emit signal for initial state. Verify app starts and `is_connected` has a value without emitting signal.

## 2. OfflineAnswerQueue Service Setup

- [ ] 2.1 Create `autoload/offline_answer_queue.gd` with service stub and register as autoload in `project.godot`. Verify the service loads without errors on app start.

- [ ] 2.2 Implement signals: `answer_queued`, `sync_started`, `sync_failed`, `answer_synced`, `all_answers_synced`. Verify all signals are defined in the script.

- [ ] 2.3 Implement encrypted queue file storage at a known location (e.g., `user://offline_answers.cache`) using Godot's encrypted file API. Verify file is created and encrypted after first queue write.

- [ ] 2.4 Implement `queue_answer(match_id: String, round: int, question_index: int, answer_index: int, player_uid: String)` method that stores answer in memory and persists to disk. Verify answer is stored and can be queried immediately.

- [ ] 2.5 Implement `get_sync_status(match_id: String) -> Dictionary` returning `{total, synced, failed, next_retry_time}`. Verify dictionary contains all keys and values are correct.

- [ ] 2.6 Implement queue file restore on `_ready()` to load any previously persisted answers from disk. Verify app restarts with queue intact by checking in-memory queue state.

## 3. OfflineAnswerQueue Sync Logic

- [ ] 3.1 Connect OfflineAnswerQueue to `NetworkStatusMonitor.connection_state_changed` signal in `_ready()`. Verify connection signal is received and sync begins on `connection_state_changed(true)`.

- [ ] 3.2 Implement `_on_connection_restored()` to call a new retry mechanism that attempts to sync all queued answers. Verify sync is triggered when connection changes from false to true.

- [ ] 3.3 Implement retry logic with exponential backoff: start at 2s, double on failure, cap at 30s. Create a backoff timer that resets on success. Verify backoff intervals increase correctly and reset on success.

- [ ] 3.4 Implement sync function that calls `UserDatabase.apply_queued_answers(match_id: String, answers: Array)` for each match's queued answers. Verify the UserDatabase method is called with correct parameters.

- [ ] 3.5 On successful sync of an answer, remove it from the queue and mark it synced in memory. Emit `answer_synced` signal. Verify answer is removed from queue and signal is emitted.

- [ ] 3.6 On sync failure, keep answer in queue and schedule next retry based on backoff interval. Emit `sync_failed` signal with error details. Verify backoff timer is scheduled and signal includes error.

- [ ] 3.7 Implement `retry_all()` method that immediately attempts sync without waiting for backoff interval. Verify retry starts immediately when called.

- [ ] 3.8 When all answers are synced, clear the queue file and emit `all_answers_synced` signal. Verify queue file is deleted and no answers remain in memory.

## 4. UserDatabase Integration

- [ ] 4.1 Add `apply_queued_answers(match_id: String, answers_array: Array) -> Dictionary` method to `autoload/user_database.gd` that accepts offline answers and applies them to match state in Firebase. Verify method signature and returns error dict or success dict.

- [ ] 4.2 Modify match state structure to include `pending_sync_answers: Array` field that stores answers submitted while offline (not yet successfully synced). Verify field is created on match initialization.

- [ ] 4.3 Test `apply_queued_answers` with mock/test Firebase data to verify answers are correctly applied to match. Verify test passes or manual testing confirms behavior.

## 5. Connection Status UI Component

- [ ] 5.1 Create `scenes/ui/components/connection_status_popup.tscn` scene with PanelContainer, Label for status message, and two buttons: "Retry" and "Dismiss". Verify scene opens in editor with all nodes present.

- [ ] 5.2 Create script for connection_status_popup that exposes methods: `show_popup()`, `hide_popup()`, and `update_sync_status(status_dict)`. Verify methods can be called without errors.

- [ ] 5.3 Implement "Retry" button to call `OfflineAnswerQueue.retry_all()` and show a loading state. Verify button click triggers retry and shows feedback.

- [ ] 5.4 Implement "Dismiss" button to hide the popup. Verify button hides popup when clicked.

- [ ] 5.5 Connect popup to `OfflineAnswerQueue` sync signals to display status: "Syncing X of Y answers", "Failed to sync - Retrying in Zs", "All answers synced!". Verify status updates in real-time as signals emit.

## 6. MainLobbyScreen Offline Integration

- [ ] 6.1 Connect `NetworkStatusMonitor.connection_state_changed` signal in `main_lobby_screen.gd`. Verify signal handler is registered in `_ready()`.

- [ ] 6.2 Create method `_on_connection_state_changed(is_connected: bool)` in main lobby screen. If not connected, instantiate and show connection_status_popup. Verify popup appears when connection is lost.

- [ ] 6.3 Add method to disable all game-start buttons when offline (Play, Find Opponent, etc.). Verify buttons are visually disabled via `disabled = true` and tooltip shows "No internet connection".

- [ ] 6.4 Add method to re-enable buttons when online. Verify buttons are enabled when connection is restored.

- [ ] 6.5 Add offline indicator to header (e.g., "Offline" label or icon in top bar). Verify indicator appears when offline and disappears when online.

- [ ] 6.6 Test on real Android device: toggle airplane mode on/off and verify UI state changes correctly.

## 7. DuelPage, ChallengePage, SocialsPage Offline Updates

- [ ] 7.1 Update `lobby_pages/duel_page.gd`, `challenge_page.gd`, `socials_page.gd` to subscribe to `NetworkStatusMonitor.connection_state_changed` in `_ready()`. Verify all three pages receive the signal.

- [ ] 7.2 Implement `_on_connection_state_changed(is_connected: bool)` in each page to disable/enable relevant game-start buttons and UI controls. Verify buttons are disabled when offline in each page.

## 8. QuizScreen Offline Gameplay Support

- [ ] 8.1 Modify `scenes/ui/quiz_screen.gd` to track `_is_offline: bool` by subscribing to `NetworkStatusMonitor.connection_state_changed`. Verify property is updated correctly.

- [ ] 8.2 When player selects an answer, check if `_is_offline` is true. If so, flag the answer with `{"submitted_offline": true, "submitted_at": Time.get_ticks_msec()}`. Verify flag is added to answer object.

- [ ] 8.3 Modify answer submission to call `OfflineAnswerQueue.queue_answer()` if offline. Verify queued answers are stored when offline.

- [ ] 8.4 When offline, show connection_status_popup as overlay on quiz screen (non-blocking). Verify popup appears but doesn't block answer input.

- [ ] 8.5 Test offline gameplay: start quiz online, disable network, answer questions, verify no errors and progression works normally.

## 9. GameplayScreen Offline Match Handling

- [ ] 9.1 Modify `scenes/ui/gameplay_screen.gd` to subscribe to `NetworkStatusMonitor.connection_state_changed`. Verify signal handler is registered.

- [ ] 9.2 When round completes, persist match state including any pending_sync_answers to local storage. Verify match state file includes pending answers after offline play.

- [ ] 9.3 When match completes (all rounds done), display local-computed results even if offline. Verify result screen shows scores based on local data.

- [ ] 9.4 Test offline match: start match online, go offline mid-round, complete remaining questions, verify results display correctly.

## 10. Category Selection Offline Support

- [ ] 10.1 Verify `category_popup_component.gd` works offline (displays pre-loaded categories, allows selection). Verify category selection functions when offline.

- [ ] 10.2 Modify gameplay_screen to allow category selection even when offline. Verify category selection works and is recorded in match state.

## 11. LiveUpdateService Connection State Integration

- [ ] 11.1 Modify `autoload/live_update_service.gd` to subscribe to `NetworkStatusMonitor.connection_state_changed`. Verify signal handler is registered.

- [ ] 11.2 When connection is restored, trigger an immediate poll (don't wait for next timer interval). Verify poll happens immediately on reconnection.

- [ ] 11.3 When connection is lost, pause polling temporarily and show connection popup. Verify polling stops when offline.

## 12. Answer Sync Integration

- [ ] 12.1 Implement backend hook: `UserDatabase.apply_queued_answers()` to accept offline answers and merge them into match state. Verify answers are correctly applied to match (can test with mock data).

- [ ] 12.2 Test sync flow: queue answers while offline, trigger reconnection, verify answers are synced and removed from queue. Verify by checking queue status and Firebase/local match state.

## 13. Edge Cases and Error Handling

- [ ] 13.1 Test app crash mid-sync: queue answers, trigger sync, force close app during sync. Restart app and verify queue is restored and sync resumes. Verify queue persists and sync continues.

- [ ] 13.2 Test rapid connectivity toggles: toggle offline/online 5+ times rapidly. Verify no duplicate syncs and queue state remains consistent. Verify sync doesn't happen multiple times for same answer.

- [ ] 13.3 Test sync with Firebase timeout: simulate network delay or timeout during apply_queued_answers. Verify backoff retry is triggered. Verify retry happens without manual intervention.

- [ ] 13.4 Test offline gameplay with multiple rounds: answer all questions while offline in multiple rounds. Verify all answers persist and sync correctly on reconnection.

## 14. Device Testing

- [ ] 14.1 Test on real Android device (not emulator): start app, verify offline state detection works with airplane mode toggle. Verify NetworkStatusMonitor detects airplane mode.

- [ ] 14.2 Test connection popup UI: toggle offline on device, verify popup appears and is readable. Verify popup is non-intrusive and allows gameplay overlay.

- [ ] 14.3 Test offline quiz: start quiz online, disable network mid-question, answer remaining questions, enable network, verify answers sync. Verify complete offline quiz flow works end-to-end.

- [ ] 14.4 Test offline match in multiplayer: in a friendly battle match, go offline during your turn, answer questions, reconnect, verify opponent can see your answers synced. Verify multiplayer sync integration works.

## 15. Verification and Integration

- [ ] 15.1 Run existing test suite (if any) to verify no regressions in existing gameplay or UI behavior. Verify all existing tests pass.

- [ ] 15.2 Verify that online gameplay (the normal path) is unaffected: start app online, play full match, verify results match expected behavior. Verify no performance regression.

- [ ] 15.3 Document offline behavior in code comments and in a brief offline-mode user guide if needed. Verify comments are clear and guide exists.
