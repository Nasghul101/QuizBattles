# uid://caiyu3bea5dhy
extends Node
## Offline Answer Queue
##
## Manages answers submitted while offline. Stores them locally with encryption,
## persists to disk, and automatically syncs to Firebase when connection is restored.
## Implements exponential backoff (2s → 4s → 8s → 30s max) for sync retries.

signal answer_queued(match_id: String, answer_data: Dictionary)
signal sync_started()
signal sync_failed(match_id: String, error_message: String)
signal answer_synced(match_id: String, answer_data: Dictionary)
signal all_answers_synced()

const QUEUE_FILE_PATH: String = "user://offline_answers.cache"
const ENCRYPTION_KEY: String = "quizbattles_offline_key_v1"
const INITIAL_BACKOFF_SECONDS: float = 2.0
const MAX_BACKOFF_SECONDS: float = 30.0

var _queue: Dictionary = {}  # match_id -> Array of answer objects
var _synced_count: Dictionary = {}  # match_id -> count of synced answers
var _failed_count: Dictionary = {}  # match_id -> count of failed sync attempts
var _backoff_timer: Timer
var _backoff_intervals: Dictionary = {}  # match_id -> current backoff interval in seconds
var _next_retry_times: Dictionary = {}  # match_id -> Time.get_ticks_msec() when to retry


func _ready() -> void:
	_load_queue_from_disk()
	
	# Setup backoff retry timer
	_backoff_timer = Timer.new()
	_backoff_timer.timeout.connect(_on_backoff_timer_timeout)
	add_child(_backoff_timer)
	
	# Connect to NetworkStatusMonitor for reconnection detection
	if NetworkStatusMonitor:
		NetworkStatusMonitor.connection_state_changed.connect(_on_connection_state_changed)


func _on_connection_state_changed(is_connected: bool) -> void:
	if is_connected:
		_on_connection_restored()


func _on_connection_restored() -> void:
	if _queue.is_empty():
		return
	
	sync_started.emit()
	_attempt_sync_all()


func _on_backoff_timer_timeout() -> void:
	# Check if any match is ready for retry
	var current_time: int = Time.get_ticks_msec()
	var matches_to_retry: Array = []
	
	for match_id in _next_retry_times.keys():
		if _next_retry_times[match_id] <= current_time:
			matches_to_retry.append(match_id)
	
	if matches_to_retry.is_empty():
		return
	
	for match_id in matches_to_retry:
		_attempt_sync_match(match_id)


func queue_answer(match_id: String, round: int, question_index: int, answer_index: int, player_uid: String) -> void:
	if not _queue.has(match_id):
		_queue[match_id] = []
		_synced_count[match_id] = 0
		_failed_count[match_id] = 0
		_backoff_intervals[match_id] = INITIAL_BACKOFF_SECONDS
	
	var answer_data: Dictionary = {
		"match_id": match_id,
		"round": round,
		"question_index": question_index,
		"answer_index": answer_index,
		"player_uid": player_uid,
		"submitted_at": Time.get_ticks_msec(),
		"submitted_offline": true
	}
	
	_queue[match_id].append(answer_data)
	_persist_queue_to_disk()
	answer_queued.emit(match_id, answer_data)


func get_sync_status(match_id: String) -> Dictionary:
	if not _queue.has(match_id):
		return {"total": 0, "synced": 0, "failed": 0, "next_retry_time": null}
	
	var total: int = _synced_count.get(match_id, 0) + _queue[match_id].size()
	var synced: int = _synced_count.get(match_id, 0)
	var failed: int = _failed_count.get(match_id, 0)
	var next_retry: Variant = null
	
	if _next_retry_times.has(match_id):
		next_retry = _next_retry_times[match_id]
	
	return {
		"total": total,
		"synced": synced,
		"failed": failed,
		"next_retry_time": next_retry
	}


func retry_all() -> void:
	if _queue.is_empty():
		return
	
	# Reset all backoff intervals and retry times
	for match_id in _queue.keys():
		_backoff_intervals[match_id] = INITIAL_BACKOFF_SECONDS
		_next_retry_times.erase(match_id)
	
	sync_started.emit()
	_attempt_sync_all()


func _attempt_sync_all() -> void:
	for match_id in _queue.keys():
		if _queue[match_id].size() > 0:
			_attempt_sync_match.call_deferred(match_id)


func _attempt_sync_match(match_id: String) -> void:
	if not _queue.has(match_id) or _queue[match_id].is_empty():
		return
	
	var answers: Array = _queue[match_id].duplicate()
	
	# Call UserDatabase.apply_queued_answers
	if not UserDatabase:
		_schedule_retry(match_id, "UserDatabase not available")
		return
	
	# Attempt sync with error handling
	var result = await UserDatabase.apply_queued_answers(match_id, answers)
	
	if result.get("success", false):
		_on_sync_success(match_id)
	else:
		var error_message: String = result.get("message", "Unknown error")
		_schedule_retry(match_id, error_message)


func _on_sync_success(match_id: String) -> void:
	if _queue.has(match_id):
		# Move answers from queue to synced
		var answers_synced: int = _queue[match_id].size()
		_synced_count[match_id] = _synced_count.get(match_id, 0) + answers_synced
		
		# Emit signal for each answer (or batch)
		for answer in _queue[match_id]:
			answer_synced.emit(match_id, answer)
		
		# Clear queue for this match
		_queue.erase(match_id)
		_next_retry_times.erase(match_id)
		_backoff_intervals[match_id] = INITIAL_BACKOFF_SECONDS
		
		_persist_queue_to_disk()
		
		# Check if all queues are empty
		if _queue.is_empty():
			all_answers_synced.emit()


func _schedule_retry(match_id: String, error_message: String) -> void:
	var interval: float = _backoff_intervals.get(match_id, INITIAL_BACKOFF_SECONDS)
	interval = minf(interval * 2.0, MAX_BACKOFF_SECONDS)
	_backoff_intervals[match_id] = interval
	
	var retry_time: int = Time.get_ticks_msec() + int(interval * 1000)
	_next_retry_times[match_id] = retry_time
	
	sync_failed.emit(match_id, error_message)
	
	# Start backoff timer if not already running
	if not _backoff_timer.is_stopped():
		_backoff_timer.stop()
	_backoff_timer.wait_time = 1.0  # Check every 1 second
	_backoff_timer.start()


func _persist_queue_to_disk() -> void:
	# Prepare data to save
	var save_data: Dictionary = {
		"queue": _queue,
		"synced_count": _synced_count,
		"failed_count": _failed_count
	}
	
	var file: FileAccess = FileAccess.open_encrypted_with_pass(QUEUE_FILE_PATH, FileAccess.WRITE, ENCRYPTION_KEY)
	if file:
		file.store_var(save_data)


func _load_queue_from_disk() -> void:
	if not FileAccess.file_exists(QUEUE_FILE_PATH):
		return
	
	var file: FileAccess = FileAccess.open_encrypted_with_pass(QUEUE_FILE_PATH, FileAccess.READ, ENCRYPTION_KEY)
	if file:
		var loaded_data = file.get_var()
		if loaded_data is Dictionary:
			_queue = loaded_data.get("queue", {})
			_synced_count = loaded_data.get("synced_count", {})
			_failed_count = loaded_data.get("failed_count", {})
			
			# Initialize backoff intervals for loaded matches
			for match_id in _queue.keys():
				if not _backoff_intervals.has(match_id):
					_backoff_intervals[match_id] = INITIAL_BACKOFF_SECONDS
