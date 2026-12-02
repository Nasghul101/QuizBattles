# uid://dgcgt0oncsg1q
extends Node

signal matches_changed()
signal friends_changed()
signal notification_action_taken(data: Dictionary, action: String)
signal baseline_data_ready()

const MODE_RANDOM: String = "random"

var events: Array[String] = []
var navigations: Array[String] = []
var create_calls: int = 0
var _baseline_ready: bool = true
var signed_in: bool = true
var current_user: Dictionary = {"username": "player"}
var sign_in_result: Dictionary = {"success": true}
var create_user_result: Dictionary = {"success": true}
var google_registration_result: Dictionary = {"success": true}
var google_result: Dictionary = {"success": true, "id_token": "test"}
var search_result: Dictionary = {"success": false, "message": "test failure"}
var friend_result: Dictionary = {"success": true}


func reset_test_state() -> void:
    events.clear()
    navigations.clear()
    create_calls = 0


func show_action(key: String) -> void:
    events.append(key)


func sign_in(_email: String = "", _password: String = "") -> Dictionary:
    if name == "GoogleSignInService":
        return google_result
    return sign_in_result


func create_user(_username: String, _password: String, _email: String) -> Dictionary:
    create_calls += 1
    return create_user_result


func send_email_verification() -> Dictionary:
    return {"success": true}


func register_with_google(_token: String, _display_name: String, _email: String) -> Dictionary:
    return google_registration_result


func is_available() -> bool:
    return true


func remember_session() -> bool:
    return true


func navigate_to_scene(_name: String, _previous: String = "") -> void:
    navigations.append(_name)


func is_signed_in() -> bool:
    return signed_in


func find_random_opponent() -> Dictionary:
    return search_result


func add_notification(_username: String, _notification: Dictionary) -> Dictionary:
    return friend_result


func get_all_matches_for_player(_username: String) -> Array:
    return []


func has_random_search() -> bool:
    return false


func get_match_mode(_match_data: Dictionary) -> String:
    return MODE_RANDOM


func get_match(_match_id: String) -> Dictionary:
    return {}


func get_friends(_username: String) -> Array:
    return []


func get_user_data_for_display(_username: String) -> Dictionary:
    return {}


func _generate_placeholder_category_stats() -> Dictionary:
    return {}


func search_users_by_username(_query: String) -> Array:
    return []


func get_color_codes() -> Dictionary:
    return {"miscellaneous": {"App foreground": Color.WHITE}}


func change_scene(_scene: String, _data: Dictionary = {}) -> void:
    pass
