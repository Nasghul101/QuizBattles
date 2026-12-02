# uid://crgllh8ra14m4
extends Node

const Login = preload("res://scenes/ui/account_ui/register_login_screen.gd")
const Registration = preload("res://scenes/ui/account_ui/account_registration_screen.gd")
const Challenge = preload("res://scenes/ui/lobby_pages/challenge_page.gd")
const Socials = preload("res://scenes/ui/lobby_pages/socials_page.gd")

class SearchCard extends Control:
    func set_searching() -> void:
        pass

    func set_idle() -> void:
        pass

var failures: int = 0


func _ready() -> void:
    _run_tests.call_deferred()


func _check(condition: bool, description: String) -> void:
    if not condition:
        failures += 1
        printerr("FAIL: ", description)


func _run_tests() -> void:
    var database: Node = get_node("/root/UserDatabase")
    var recorder: Node = get_node("/root/ToastFeedback")
    var google: Node = get_node("/root/GoogleSignInService")
    var navigation: Node = get_node("/root/Utils")
    if not database.has_method("reset_test_state") or not recorder.has_method("reset_test_state"):
        printerr("Run action tests only in the isolated mock project.")
        get_tree().quit(1)
        return

    var login = Login.new()
    login.email_input = LineEdit.new()
    login.password_input = LineEdit.new()
    login.log_in_button = TextureButton.new()
    login.add_child(login.email_input)
    login.add_child(login.password_input)
    login.add_child(login.log_in_button)
    login.email_input.text = "player@example.test"
    login.password_input.text = "password"
    database.set("sign_in_result", {"success": false, "error_code": "TEST", "message": "test failure"})
    await login._on_log_in_button_pressed()
    _check(recorder.get("events") == ["TOAST_LOGIN_FAILED"], "failed login reports one failure")
    _check(login._login_failed, "failed login retains existing button behavior")
    _check(navigation.get("navigations").is_empty(), "failed login does not navigate")
    recorder.call("reset_test_state")
    database.set("sign_in_result", {"success": true})
    await login._on_log_in_button_pressed()
    _check(recorder.get("events") == ["TOAST_LOGIN_SUCCESS"], "successful login reports one success")
    _check(navigation.get("navigations") == ["account_management"], "successful login preserves navigation")
    login.free()

    var registration = Registration.new()
    registration.name_input = LineEdit.new()
    registration.password_input = LineEdit.new()
    registration.password_confirm = LineEdit.new()
    registration.email_input = LineEdit.new()
    registration.create_account_button = TextureButton.new()
    registration.google_sign_in_button = Button.new()
    for control: Node in [
        registration.name_input, registration.password_input, registration.password_confirm,
        registration.email_input, registration.create_account_button, registration.google_sign_in_button
    ]:
        registration.add_child(control)
    registration.name_input.text = "player"
    registration.email_input.text = "player@example.test"
    registration.password_input.text = "password"
    registration.password_confirm.text = "different"
    recorder.call("reset_test_state")
    navigation.call("reset_test_state")
    database.call("reset_test_state")
    await registration._on_create_account_button_pressed()
    _check(recorder.get("events") == ["TOAST_PASSWORD_MISMATCH"], "password mismatch is reported")
    _check(database.get("create_calls") == 0, "password mismatch makes no account request")

    registration.password_confirm.text = "password"
    recorder.call("reset_test_state")
    database.set("create_user_result", {"success": false, "error_code": "TEST", "message": "test failure"})
    await registration._on_create_account_button_pressed()
    _check(recorder.get("events") == ["TOAST_REGISTRATION_FAILED"], "account creation failure is reported")

    recorder.call("reset_test_state")
    database.set("create_user_result", {"success": true})
    database.set("sign_in_result", {"success": false, "error_code": "TEST", "message": "test failure"})
    await registration._on_create_account_button_pressed()
    _check(recorder.get("events") == ["TOAST_REGISTRATION_SIGN_IN_FAILED"], "partial registration is not reported as full success")
    _check(navigation.get("navigations") == ["register_login"], "partial registration returns to login")

    recorder.call("reset_test_state")
    navigation.call("reset_test_state")
    database.set("sign_in_result", {"success": true})
    await registration._on_create_account_button_pressed()
    _check(recorder.get("events") == ["TOAST_REGISTRATION_SUCCESS"], "completed registration reports one success")
    _check(navigation.get("navigations") == ["account_management"], "completed registration preserves navigation")

    recorder.call("reset_test_state")
    google.set("google_result", {"success": false, "error_code": "TEST", "message": "test failure"})
    await registration._on_google_sign_in_button_pressed()
    _check(recorder.get("events") == ["TOAST_LOGIN_FAILED"], "Google chooser failure is reported")

    recorder.call("reset_test_state")
    google.set("google_result", {"success": true, "id_token": "test"})
    database.set("google_registration_result", {"success": false, "error_code": "TEST", "message": "test failure"})
    await registration._on_google_sign_in_button_pressed()
    _check(recorder.get("events") == ["TOAST_LOGIN_FAILED"], "Google profile failure is reported")

    recorder.call("reset_test_state")
    database.set("google_registration_result", {"success": true})
    await registration._on_google_sign_in_button_pressed()
    _check(recorder.get("events") == ["TOAST_LOGIN_SUCCESS"], "completed Google sign-in reports one success")
    registration.free()

    recorder.call("reset_test_state")
    database.set("signed_in", false)
    var challenge = Challenge.new()
    challenge.search_card = SearchCard.new()
    challenge.add_child(challenge.search_card)
    await challenge._on_search_card_pressed()
    _check(recorder.get("events") == ["TOAST_MATCHMAKING_FAILED"], "failed matchmaking is reported")
    challenge.free()

    recorder.call("reset_test_state")
    database.set("signed_in", true)
    database.set("friend_result", {"success": false, "error_code": "TEST", "message": "test failure"})
    var socials = Socials.new()
    socials.send_friend_request_button = Button.new()
    socials.add_child(socials.send_friend_request_button)
    socials.selected_username = "friend"
    await socials._on_send_friend_request_button_pressed()
    _check(recorder.get("events") == ["TOAST_FRIEND_REQUEST_FAILED"], "failed friend request is reported")
    recorder.call("reset_test_state")
    database.set("friend_result", {"success": true})
    await socials._on_send_friend_request_button_pressed()
    _check(recorder.get("events") == ["TOAST_FRIEND_REQUEST_SENT"], "successful friend request is reported")
    socials.free()

    if failures == 0:
        print("Toast action tests passed")
    get_tree().quit(1 if failures else 0)
