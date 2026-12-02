# uid://cddv38qnwivht
extends Node

const Feedback = preload("res://autoload/toast_feedback.gd")

class FakeFeedback extends Feedback:
    var android: bool = true
    var messages: Array[String] = []

    func _is_android() -> bool:
        return android

    func _show_android_toast(message: String) -> void:
        messages.append(message)


class MissingRuntimeFeedback extends Feedback:
    func _get_android_runtime() -> Object:
        return null


class EmptyRuntime extends RefCounted:
    func getActivity() -> Object:
        return null


class MissingActivityFeedback extends Feedback:
    var runtime: EmptyRuntime = EmptyRuntime.new()

    func _get_android_runtime() -> Object:
        return runtime


var failures: int = 0


func _ready() -> void:
    _run_tests.call_deferred()


func _check(condition: bool, description: String) -> void:
    if not condition:
        failures += 1
        printerr("FAIL: ", description)


func _run_tests() -> void:
    if not NetworkStatusMonitor.has_method("is_toast_test_fixture"):
        printerr("Run feedback tests only in the isolated mock project.")
        get_tree().quit(1)
        return
    var startup_feedback: FakeFeedback = FakeFeedback.new()
    add_child(startup_feedback)
    await get_tree().process_frame
    await get_tree().process_frame
    _check(
        startup_feedback.messages.size() == (0 if NetworkStatusMonitor.is_connected else 1),
        "initial offline state is reported once"
    )
    var screen: Node = Node.new()
    add_child(screen)
    screen.free()
    _check(startup_feedback.messages.size() == 1, "screen changes do not repeat startup feedback")
    NetworkStatusMonitor.connection_state_changed.emit(true)
    _check(startup_feedback.messages.size() == 2, "connection listener reports restoration")
    NetworkStatusMonitor.connection_state_changed.emit(false)
    _check(startup_feedback.messages.size() == 2, "initial offline event is not repeated")
    OfflineAnswerQueue.sync_failed.emit("match", "private error")
    OfflineAnswerQueue.sync_failed.emit("match", "private error")
    _check(startup_feedback.messages.size() == 3, "sync listener coalesces retries")
    OfflineAnswerQueue.all_answers_synced.emit()
    _check(startup_feedback.messages.size() == 4, "sync listener reports completion")
    startup_feedback.free()

    var feedback: FakeFeedback = FakeFeedback.new()
    feedback.android = false
    feedback.show_action("TOAST_LOGIN_SUCCESS")
    _check(feedback.messages.is_empty(), "non-Android events do not show UI")
    feedback.android = true
    feedback._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    feedback.show_action("TOAST_LOGIN_SUCCESS")
    _check(feedback.messages.is_empty(), "background events are discarded")
    feedback._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    feedback.show_action("TOAST_LOGIN_SUCCESS")
    feedback.show_action("TOAST_LOGIN_SUCCESS")
    _check(feedback.messages.size() == 2, "separate actions are not coalesced")

    feedback.messages.clear()
    feedback.show_passive("TOAST_CONNECTION_OFFLINE")
    feedback.show_passive("TOAST_CONNECTION_OFFLINE")
    _check(feedback.messages.size() == 1, "duplicate passive events are coalesced")
    feedback._last_passive_toast["TOAST_CONNECTION_OFFLINE"] = Time.get_ticks_msec() - 5000
    feedback.show_passive("TOAST_CONNECTION_OFFLINE")
    _check(feedback.messages.size() == 2, "passive cooldown expires after five seconds")
    feedback._on_connection_state_changed(true)
    _check(feedback.messages.size() == 3, "different connection transitions are distinct")

    feedback.messages.clear()
    feedback._on_sync_failed("match", "private backend details")
    feedback._on_sync_failed("match", "private backend details")
    _check(feedback.messages.size() == 1, "sync retries report only the first failure")
    feedback._on_all_answers_synced()
    _check(feedback.messages.size() == 2, "sync completion is reported")
    feedback._last_passive_toast.clear()
    feedback._on_sync_failed("match", "private backend details")
    _check(feedback.messages.size() == 3, "a later sync episode can report failure")
    for message: String in feedback.messages:
        _check(not message.contains("private backend details"), "backend errors are not displayed")

    var keys: Array[String] = [
        "TOAST_LOGIN_SUCCESS", "TOAST_LOGIN_FAILED", "TOAST_REGISTRATION_SUCCESS",
        "TOAST_REGISTRATION_FAILED", "TOAST_REGISTRATION_SIGN_IN_FAILED", "TOAST_PASSWORD_MISMATCH",
        "TOAST_CONNECTION_OFFLINE", "TOAST_CONNECTION_ONLINE", "TOAST_SYNC_FAILED",
        "TOAST_SYNC_COMPLETE", "TOAST_MATCHMAKING_FAILED", "TOAST_FRIEND_REQUEST_SENT",
        "TOAST_FRIEND_REQUEST_FAILED"
    ]
    for locale: String in ["en", "de", "zh_TW"]:
        TranslationServer.set_locale(locale)
        for key: String in keys:
            var translated: String = feedback.tr(key)
            _check(translated != key and not translated.is_empty(), key + " resolves for " + locale)

    var missing_runtime: MissingRuntimeFeedback = MissingRuntimeFeedback.new()
    missing_runtime._show_android_toast("test")
    var missing_activity: MissingActivityFeedback = MissingActivityFeedback.new()
    missing_activity._show_android_toast("test")
    missing_runtime.free()
    missing_activity.free()
    feedback.free()
    if failures == 0:
        print("Toast feedback tests passed")
    get_tree().quit(1 if failures else 0)
