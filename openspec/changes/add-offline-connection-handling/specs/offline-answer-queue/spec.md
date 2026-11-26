## Purpose

Enables quiz answers submitted while offline to be persisted locally and automatically synced to Firebase when connectivity is restored, ensuring no data loss during network interruptions.

## ADDED Requirements

### Requirement: Offline answer queue service exists
The system SHALL provide an `OfflineAnswerQueue` autoload service at `autoload/offline_answer_queue.gd` that manages answers submitted while offline.

#### Scenario: Service is available as autoload
- **WHEN** the app starts
- **THEN** `OfflineAnswerQueue` is immediately available as an autoload node
- **AND** any previously persisted offline answers are loaded from disk

### Requirement: Queue stores answers with match and player context
The OfflineAnswerQueue SHALL accept answers submitted during offline gameplay and store them with sufficient context: match_id, round number, question index, selected answer, timestamp, and player UID.

#### Scenario: Queue answer during offline gameplay
- **WHEN** a player submits an answer while the device is offline
- **AND** calls `OfflineAnswerQueue.queue_answer(match_id: String, round: int, question_index: int, answer_index: int, player_uid: String)`
- **THEN** the answer is stored in memory in the queue
- **AND** the answer is immediately persisted to disk
- **AND** a `answer_queued` signal is emitted with the queued answer data

### Requirement: Queue persists to disk
Answers in the queue SHALL be encrypted and persisted to disk using Godot's encrypted file API (consistent with LocalCache implementation).

#### Scenario: Restart app with pending answers
- **WHEN** answers are queued offline
- **AND** the player closes and restarts the app while still offline
- **THEN** the app restores the queue from disk on startup
- **AND** the queued answers remain intact in memory
- **AND** no answers are lost between sessions

### Requirement: Queue syncs on connection recovery
When NetworkStatusMonitor emits `connection_state_changed(true)`, the OfflineAnswerQueue SHALL automatically begin syncing all queued answers to Firebase.

#### Scenario: Automatic sync on reconnection
- **WHEN** the device is offline with queued answers
- **AND** NetworkStatusMonitor detects that connectivity is restored
- **THEN** OfflineAnswerQueue receives the connection_state_changed(true) signal
- **AND** automatically begins syncing queued answers to Firebase
- **AND** emits `sync_started` signal

### Requirement: Queue implements retry logic with exponential backoff
If a sync attempt fails, the queue SHALL retry with exponential backoff: initial 2 seconds, doubling on each failure, capping at 30 seconds max.

#### Scenario: Sync failure and retry
- **WHEN** syncing an answer to Firebase fails (network error, timeout)
- **THEN** the queue retries after 2 seconds
- **AND** if that fails, retries after 4 seconds
- **AND** continues doubling intervals up to 30 seconds max
- **AND** emits `sync_failed(match_id, error_message)` after each failure

#### Scenario: Successful sync after retries
- **WHEN** a sync attempt fails and is retried
- **AND** a retry succeeds
- **THEN** the backoff counter resets for future syncs
- **AND** the answer is removed from the queue
- **AND** `answer_synced(match_id, answer_data)` signal is emitted

### Requirement: Queue exposes sync status per match
The OfflineAnswerQueue SHALL provide a method `get_sync_status(match_id: String) -> Dictionary` that returns: total queued answers for the match, successfully synced count, failed sync count, and next retry time (or null if not retrying).

#### Scenario: Check sync progress for a match
- **WHEN** a player calls `OfflineAnswerQueue.get_sync_status(some_match_id)`
- **THEN** a Dictionary is returned with keys: `total`, `synced`, `failed`, `next_retry_time`
- **AND** `total` = answers queued + answers synced for this match
- **AND** `synced` = count of successfully synced answers
- **AND** `failed` = count of failed sync attempts still retrying

### Requirement: Queue sends answers to LiveUpdateService hook
When sync succeeds, the OfflineAnswerQueue SHALL call a new hook `UserDatabase.apply_queued_answers(match_id: String, answers_array: Array)` to apply the queued answers to the match in Firestore (or backend).

#### Scenario: Apply queued answers after sync
- **WHEN** sync succeeds for a batch of offline answers
- **THEN** OfflineAnswerQueue calls `UserDatabase.apply_queued_answers(match_id, answers_array)`
- **AND** waits for the result
- **AND** marks answers as synced only on success

### Requirement: Queue handles manual retry
The OfflineAnswerQueue SHALL provide a method `retry_all()` that immediately attempts to sync all queued answers without waiting for the next backoff interval.

#### Scenario: User manually triggers retry
- **WHEN** sync has failed and answers are queued
- **AND** the user taps a "Retry" button in the UI
- **THEN** `OfflineAnswerQueue.retry_all()` is called
- **AND** syncing resumes immediately without waiting for backoff timer
- **AND** `sync_started` signal is emitted

### Requirement: Queue clears on successful full sync
When all answers in the queue have been successfully synced to Firebase, the queue SHALL clear them from disk.

#### Scenario: Clear queue after full sync
- **WHEN** all queued answers have been successfully synced
- **THEN** the queue is emptied
- **AND** the persistent queue file on disk is cleared
- **AND** `all_answers_synced` signal is emitted
