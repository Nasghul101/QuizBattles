# uid://begeilfnopqcw
extends Node
## Presents short Android toasts for selected player-facing outcomes.

const PASSIVE_COOLDOWN_MSEC: int = 5000

var _foreground: bool = true
var _last_passive_toast: Dictionary = {}
var _sync_failure_reported: bool = false


func _ready() -> void:
    # This autoload precedes the monitor so focus is updated before its focus-in check.
    _connect_sources.call_deferred()


func _connect_sources() -> void:
    NetworkStatusMonitor.connection_state_changed.connect(_on_connection_state_changed)
    OfflineAnswerQueue.sync_failed.connect(_on_sync_failed)
    OfflineAnswerQueue.all_answers_synced.connect(_on_all_answers_synced)
    if not NetworkStatusMonitor.is_connected:
        show_passive("TOAST_CONNECTION_OFFLINE")


func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        _foreground = false
    elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
        _foreground = true


## Show feedback for an explicit player action without passive-event coalescing.
func show_action(message_key: String) -> void:
    if _can_show():
        _show_android_toast(tr(message_key))


## Coalesce repeated passive events with the same translation key.
func show_passive(message_key: String) -> void:
    if not _can_show():
        return
    var now: int = Time.get_ticks_msec()
    if _last_passive_toast.has(message_key) and now - _last_passive_toast[message_key] < PASSIVE_COOLDOWN_MSEC:
        return
    _last_passive_toast[message_key] = now
    _show_android_toast(tr(message_key))


func _can_show() -> bool:
    return _is_android() and _foreground


func _is_android() -> bool:
    return OS.get_name() == "Android"


func _on_connection_state_changed(is_connected: bool) -> void:
    show_passive("TOAST_CONNECTION_ONLINE" if is_connected else "TOAST_CONNECTION_OFFLINE")


func _on_sync_failed(_match_id: String, _error_message: String) -> void:
    if not _sync_failure_reported:
        _sync_failure_reported = true
        show_passive("TOAST_SYNC_FAILED")


func _on_all_answers_synced() -> void:
    _sync_failure_reported = false
    show_passive("TOAST_SYNC_COMPLETE")


func _show_android_toast(message: String) -> void:
    var android_runtime: Object = _get_android_runtime()
    if android_runtime == null:
        push_warning("Android toast unavailable: AndroidRuntime singleton not found")
        return
    var activity: Object = android_runtime.getActivity()
    if activity == null or JavaClassWrapper.get_exception() != null:
        push_warning("Android toast unavailable: no Android activity")
        return
    var toast_callable: Callable = func() -> void:
        var has_focus: bool = activity.hasWindowFocus()
        if JavaClassWrapper.get_exception() != null:
            push_warning("Android toast unavailable: could not check activity focus")
            return
        if not has_focus:
            return
        var toast_class = JavaClassWrapper.wrap("android.widget.Toast")
        if toast_class == null or JavaClassWrapper.get_exception() != null:
            push_warning("Android toast unavailable: could not access Toast class")
            return
        var toast = toast_class.makeText(activity, message, toast_class.LENGTH_SHORT)
        if toast == null or JavaClassWrapper.get_exception() != null:
            push_warning("Android toast unavailable: could not create toast")
            return
        toast.show()
        if JavaClassWrapper.get_exception() != null:
            push_warning("Android toast unavailable: could not display toast")
    var runnable: Object = android_runtime.createRunnableFromGodotCallable(toast_callable)
    if runnable == null:
        push_warning("Android toast unavailable: could not create UI-thread runnable")
        return
    activity.runOnUiThread(runnable)
    if JavaClassWrapper.get_exception() != null:
        push_warning("Android toast unavailable: could not schedule UI-thread runnable")


func _get_android_runtime() -> Object:
    return Engine.get_singleton("AndroidRuntime")
