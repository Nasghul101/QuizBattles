# uid://c2rr42dvrh5t
extends MarginContainer
## Connection Status Popup
##
## Displays connection status to the user and allows manual retry of syncing.
## Connected to OfflineAnswerQueue signals to show real-time sync progress.

@onready var pop_up_background: Panel = $PopUpBackground
@onready var status_label: Label = $PopUpBackground/MarginContainer/VBoxContainer/StatusLabel
@onready var sync_status_label: Label = $PopUpBackground/MarginContainer/VBoxContainer/SyncStatusLabel
@onready var retry_button: Button = $PopUpBackground/MarginContainer/VBoxContainer/HBoxContainer/RetryButton
@onready var dismiss_button: Button = $PopUpBackground/MarginContainer/VBoxContainer/HBoxContainer/DismissButton

var _is_syncing: bool = false


func _ready() -> void:
	hide()
	retry_button.pressed.connect(_on_retry_button_pressed)
	dismiss_button.pressed.connect(_on_dismiss_button_pressed)
	
	# Connect to offline answer queue signals
	if OfflineAnswerQueue:
		OfflineAnswerQueue.sync_started.connect(_on_sync_started)
		OfflineAnswerQueue.sync_failed.connect(_on_sync_failed)
		OfflineAnswerQueue.answer_synced.connect(_on_answer_synced)
		OfflineAnswerQueue.all_answers_synced.connect(_on_all_answers_synced)


func show_popup() -> void:
	show()
	pop_up_background.grab_focus()


func hide_popup() -> void:
	hide()


func update_sync_status(status_dict: Dictionary) -> void:
	if status_dict.is_empty():
		sync_status_label.text = ""
		return
	
	var total: int = status_dict.get("total", 0)
	var synced: int = status_dict.get("synced", 0)
	var failed: int = status_dict.get("failed", 0)
	var next_retry_time: float = status_dict.get("next_retry_time", 0.0)
	
	if total == 0:
		sync_status_label.text = ""
		return
	
	if synced == total:
		sync_status_label.text = "All answers synced!"
		return
	
	if failed > 0 and next_retry_time > 0:
		var retry_in_secs: float = max(0, (next_retry_time - Time.get_ticks_msec()) / 1000.0)
		sync_status_label.text = "Failed to sync - Retrying in %.0fs" % retry_in_secs
	else:
		sync_status_label.text = "Syncing %d of %d answers" % [synced, total]


func _on_retry_button_pressed() -> void:
	if OfflineAnswerQueue:
		retry_button.disabled = true
		_is_syncing = true
		OfflineAnswerQueue.retry_all()


func _on_dismiss_button_pressed() -> void:
	hide_popup()


func _on_sync_started() -> void:
	_is_syncing = true
	status_label.text = "Syncing answers..."
	retry_button.disabled = true


func _on_sync_failed(match_id: String, error_message: String) -> void:
	status_label.text = "Connection failed"
	sync_status_label.text = "Error: %s" % error_message
	retry_button.disabled = false


func _on_answer_synced(match_id: String, answer_data: Dictionary) -> void:
	retry_button.disabled = false
	var status: Dictionary = OfflineAnswerQueue.get_sync_status(match_id)
	update_sync_status(status)


func _on_all_answers_synced() -> void:
	status_label.text = "Connected!"
	sync_status_label.text = "All answers synced successfully"
	retry_button.disabled = true
	_is_syncing = false
	
	await get_tree().create_timer(2.0).timeout
	hide_popup()
