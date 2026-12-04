# uid://tfgi6sv75t2q
extends Node
## Dev-only visual tour against the Firebase emulators (never production: demo project only).
##
## Run with the emulators started (npm run emulators):
##   Godot --path . res://tools/ui_tour.tscn -- <steps>
## steps: comma list of lobby, account, gameplay (default: lobby,account,gameplay)
## Creates throwaway users tourone/tourtwo and a match between them, then saves PNGs
## to user://tour_<step>_<level>.png (printed as TOUR <path>).

const PASSWORD: String = "Tour-pass-123"
const LEVELS: Array = [EffectsSettings.Level.FULL, EffectsSettings.Level.REDUCED, EffectsSettings.Level.OFF]

var _match_id: String = ""
var _failures: int = 0


func _ready() -> void:
    # Detach from current_scene so TransitionManager's scene swaps do not free this runner.
    get_tree().current_scene = null
    run.call_deferred()


func run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    var steps: PackedStringArray = (args[0] if not args.is_empty() else "lobby,account,gameplay").split(",")
    if not LocalCache.session_restore_done:
        await LocalCache.session_restore_finished

    await _ensure_user("tourtwo")
    UserDatabase.sign_out()
    await _ensure_user("tourone")
    _match_id = await UserDatabase.create_match("tourone", "tourtwo", 6, 3)
    print("TOUR match_id=", _match_id)
    if _match_id.is_empty():
        _failures += 1

    var original: EffectsSettings.Level = EffectsSettings.level
    for level: EffectsSettings.Level in LEVELS:
        EffectsSettings.set_level(level)
        for step: String in steps:
            match step:
                "lobby":
                    await _tour_lobby(level)
                "account":
                    await _tour_account(level)
                "gameplay":
                    await _tour_gameplay(level)
                "play":
                    await _play_round(level)
                "full_match":
                    await _play_full_match(level)
                "lobby_match":
                    await _open_match_from_lobby(level)
                "social":
                    await _friend_request_flow(level)
                "random":
                    await _random_match_flow(level)
    EffectsSettings.set_level(original)
    print("TOUR DONE failures=", _failures)
    get_tree().quit(1 if _failures > 0 else 0)


func _ensure_user(username: String) -> void:
    var email: String = "%s@example.test" % username
    var result: Dictionary = await UserDatabase.create_user(username, PASSWORD, email)
    if not result.get("success", false):
        result = await UserDatabase.sign_in(email, PASSWORD)
    print("TOUR user ", username, " success=", result.get("success", false))
    if not result.get("success", false):
        _failures += 1


func _replace_scene(path: String, params: Dictionary = {}) -> Node:
    await TransitionManager.change_scene(path, params)
    # Wait for the reveal to finish and the scene to settle.
    await get_tree().create_timer(1.2).timeout
    return get_tree().current_scene


func _snap(step: String, level: EffectsSettings.Level) -> void:
    await get_tree().create_timer(0.6).timeout
    await RenderingServer.frame_post_draw
    var path: String = "user://tour_%s_%s.png" % [step, EffectsSettings.Level.keys()[level].to_lower()]
    get_viewport().get_texture().get_image().save_png(path)
    print("TOUR ", ProjectSettings.globalize_path(path))


func _tour_lobby(level: EffectsSettings.Level) -> void:
    var lobby: Node = await _replace_scene("res://scenes/ui/main_lobby_screen.tscn")
    if lobby == null:
        _failures += 1
        return
    if lobby.has_method("finish_startup") and not lobby.initial_load_done:
        await lobby.initial_load_finished
    for page: int in range(4):
        lobby._on_navigation_bar_page_changed(page)
        await _snap("lobby%d" % page, level)


func _tour_account(level: EffectsSettings.Level) -> void:
    await _replace_scene("res://scenes/ui/account_ui/account_management_screen.tscn")
    await _snap("account", level)


func _tour_gameplay(level: EffectsSettings.Level) -> void:
    var screen: Node = await _replace_scene("res://scenes/ui/gameplay_screen.tscn", {"match_id": _match_id})
    if screen == null:
        _failures += 1
        return
    await _snap("gameplay", level)


func _check(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
    print(("PASS " if condition else "FAIL "), label)


## Wait until the callable returns true; false on timeout.
func _wait_until(condition: Callable, timeout_seconds: float = 12.0) -> bool:
    var waited: float = 0.0
    while not condition.call():
        await get_tree().process_frame
        waited += get_process_delta_time()
        if waited > timeout_seconds:
            return false
    return true


## Tap the first match card in the lobby and expect the gameplay screen to open for that match.
func _open_match_from_lobby(level: EffectsSettings.Level) -> void:
    var level_name: String = EffectsSettings.Level.keys()[level]
    var lobby: Node = await _replace_scene("res://scenes/ui/main_lobby_screen.tscn")
    if not lobby.initial_load_done:
        await lobby.initial_load_finished
    lobby._on_navigation_bar_page_changed(2)
    await get_tree().create_timer(0.8).timeout
    var battle_page: Node = lobby.pages_container.get_child(2)
    var card: Button = battle_page.friend_list_l.get_child(0) as Button
    _check(card != null, "%s: lobby shows a match card" % level_name)
    card.pressed.emit()
    await get_tree().create_timer(2.0).timeout
    var scene_name: String = String(get_tree().current_scene.name) if get_tree().current_scene != null else ""
    _check(scene_name == "GameplayScreen", "%s: card opens the gameplay screen (%s)" % [level_name, scene_name])


## Play a complete 6-round match as both users: tourone answers everything correctly and
## tourtwo everything wrong, so tourone wins 18:0 and sees the finish reveal last.
func _play_full_match(level: EffectsSettings.Level) -> void:
    var level_name: String = EffectsSettings.Level.keys()[level]
    UserDatabase.sign_out()
    await _ensure_user("tourone")
    var full_match_id: String = await UserDatabase.create_match("tourone", "tourtwo", 6, 3)
    var screen: Node = null
    for round_number: int in range(1, 7):
        # Round 1 chooser is tourone; the chooser alternates, so tourone always finishes each round second except round 1.
        var first: String = "tourone" if round_number % 2 == 1 else "tourtwo"
        var second: String = "tourtwo" if first == "tourone" else "tourone"
        await _play_round_as(first, full_match_id, first == "tourone")
        screen = await _play_round_as(second, full_match_id, second == "tourone")
    await _wait_until(func() -> bool: return is_instance_valid(screen) and screen.finish_game_popup.visible, 30.0)
    await get_tree().create_timer(0.5).timeout
    var finished: Dictionary = await UserDatabase.get_match(full_match_id)
    _check(String(finished.status) == "finished", "%s: match finished after 6 rounds" % level_name)
    _check(screen.finish_game_popup.visible, "%s: finish popup shown to the last player" % level_name)
    _check(screen.winner_display.text.contains("tourone"), "%s: winner is tourone (%s)" % [level_name, screen.winner_display.text])
    _check(screen.final_score_p1_label.text == "18" and screen.final_score_p2_label.text == "0", "%s: final score 18:0 (%s:%s)" % [level_name, screen.final_score_p1_label.text, screen.final_score_p2_label.text])
    var burst: BurstEffect = screen._outcome_burst
    var expect_burst: bool = level == EffectsSettings.Level.FULL
    _check(burst != null and (burst.times_played > 0) == expect_burst, "%s: win burst %s" % [level_name, "plays" if expect_burst else "is silent"])
    await _snap("full_match_end", level)


## Sign in as the user, open the match and play the current round; returns the gameplay screen.
func _play_round_as(username: String, target_match_id: String, answer_correctly: bool) -> Node:
    UserDatabase.sign_out()
    await _ensure_user(username)
    var screen: Node = await _replace_scene("res://scenes/ui/gameplay_screen.tscn", {"match_id": target_match_id})
    screen._on_play_button_pressed()
    await get_tree().create_timer(0.6).timeout
    if screen.category_popup.visible:
        screen._on_category_selected(TriviaQuestionService.get_available_categories()[0])
    var quiz: Control = screen.quiz_screen
    await _wait_until(func() -> bool: return is_instance_valid(quiz) and quiz.visible)
    for _question: int in range(screen.num_questions):
        await _wait_until(func() -> bool: return is_instance_valid(quiz) and not quiz.has_answered and quiz.answer_buttons[0].answer_text != "")
        await get_tree().create_timer(0.3).timeout
        for button: TextureButton in quiz.answer_buttons:
            if (button.answer_text == quiz.correct_answer_text) == answer_correctly:
                button.pressed.emit()
                break
        await get_tree().create_timer(0.3).timeout
        quiz._on_next_question_button_pressed()
        await get_tree().create_timer(0.2).timeout
    await get_tree().create_timer(1.2).timeout
    return screen


## Search for a friend in the lobby's add-friend popup and send a request (runs once, at Full).
func _friend_request_flow(level: EffectsSettings.Level) -> void:
    if level != EffectsSettings.Level.FULL:
        return
    UserDatabase.sign_out()
    await _ensure_user("tourone")
    var lobby: Node = await _replace_scene("res://scenes/ui/main_lobby_screen.tscn")
    if not lobby.initial_load_done:
        await lobby.initial_load_finished
    lobby._on_navigation_bar_page_changed(3)
    await get_tree().create_timer(0.8).timeout
    var socials: Node = lobby.pages_container.get_child(3)
    socials._on_add_new_friends_button_pressed()
    await get_tree().create_timer(0.6).timeout
    _check(socials.add_friends_popup.visible, "social: add-friend popup opens")
    socials.name_input.text = "tourt"
    socials._on_name_input_text_changed()
    await _wait_until(func() -> bool: return socials.friends_container.get_child_count() > 0, 8.0)
    var found: Button = null
    for child: Node in socials.friends_container.get_children():
        if child is Button and (child as Button).text.contains("tourtwo"):
            found = child
    _check(found != null, "social: search finds tourtwo")
    if found != null:
        found.pressed.emit()
        await get_tree().create_timer(0.3).timeout
        socials._on_send_friend_request_button_pressed()
        await get_tree().create_timer(1.5).timeout
        # Notifications are readable only by their owner, so check as tourtwo
        UserDatabase.sign_out()
        await _ensure_user("tourtwo")
        var inbox: Array = await UserDatabase.get_notifications("tourtwo")
        _check(inbox.size() > 0, "social: friend request notification delivered to tourtwo (%d notifications)" % inbox.size())


## Two fresh users search for a random opponent and get matched (runs once, at Full).
func _random_match_flow(level: EffectsSettings.Level) -> void:
    if level != EffectsSettings.Level.FULL:
        return
    var suffix: String = str(Time.get_ticks_msec() % 100000)
    var first_user: String = "rnda" + suffix
    var second_user: String = "rndb" + suffix
    for username: String in [first_user, second_user]:
        UserDatabase.sign_out()
        await _ensure_user(username)
        var lobby: Node = await _replace_scene("res://scenes/ui/main_lobby_screen.tscn")
        if not lobby.initial_load_done:
            await lobby.initial_load_finished
        lobby._on_navigation_bar_page_changed(0)
        await get_tree().create_timer(0.6).timeout
        lobby.pages_container.get_child(0)._on_search_card_pressed()
        await get_tree().create_timer(3.0).timeout
        if username == first_user:
            _check(await UserDatabase.has_random_search(), "random: first user is searching for an opponent")
    var matches: Array = await UserDatabase.get_all_matches_for_player(second_user)
    var random_match_found: bool = false
    for found_match: Variant in matches:
        if UserDatabase.get_match_mode(found_match) == UserDatabase.MODE_RANDOM:
            random_match_found = true
    _check(random_match_found, "random: second searcher got a random match (%d matches)" % matches.size())


## Play one full round (category choice + all questions) and verify what was persisted.
func _play_round(level: EffectsSettings.Level) -> void:
    var level_name: String = EffectsSettings.Level.keys()[level]
    var round_match_id: String = await UserDatabase.create_match("tourone", "tourtwo", 6, 3)
    var screen: Node = await _replace_scene("res://scenes/ui/gameplay_screen.tscn", {"match_id": round_match_id})
    _check(screen != null and screen.name == "GameplayScreen", "%s: gameplay screen opened for new match" % level_name)
    screen._on_play_button_pressed()
    await get_tree().create_timer(0.6).timeout
    var categories: Array = TriviaQuestionService.get_available_categories()
    screen._on_category_selected(categories[0])
    var quiz: Control = screen.quiz_screen
    _check(await _wait_until(func() -> bool: return quiz.visible), "%s: quiz screen shown after category choice" % level_name)

    var correct_count: int = 0
    for question_index: int in range(screen.num_questions):
        await _wait_until(func() -> bool: return not quiz.has_answered and quiz.answer_buttons[0].answer_text != "")
        await get_tree().create_timer(0.5).timeout
        var chosen: TextureButton = null
        for button: TextureButton in quiz.answer_buttons:
            # Answer correctly on questions 1 and 2, incorrectly on question 3
            var is_correct: bool = button.answer_text == quiz.correct_answer_text
            if is_correct == (question_index < 2):
                chosen = button
                break
        chosen.pressed.emit()
        if question_index == 0:
            await _snap("play_answered", level)
        await get_tree().create_timer(0.5).timeout
        _check(quiz.next_question_button.visible, "%s: next-question button after answer %d" % [level_name, question_index + 1])
        if question_index < 2:
            correct_count += 1
        quiz._on_next_question_button_pressed()
        await get_tree().create_timer(0.3).timeout

    await get_tree().create_timer(1.5).timeout
    var saved: Dictionary = await UserDatabase.get_match(round_match_id)
    var mine: Dictionary = saved.rounds_data[0].player_answers.get("tourone", {})
    _check(bool(mine.get("answered", false)), "%s: round answers persisted" % level_name)
    _check((mine.get("results", []) as Array).size() == 3, "%s: 3 question results persisted" % level_name)
    _check(String(saved.current_turn) == "tourtwo", "%s: turn passed to opponent" % level_name)
    _check(screen.score_p1_label.text == str(correct_count), "%s: score shows %d correct (%s)" % [level_name, correct_count, screen.score_p1_label.text])
    await _snap("play_done", level)
