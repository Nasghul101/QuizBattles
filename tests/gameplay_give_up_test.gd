# uid://cqt30dgfuifvu
extends SceneTree

const PASSWORD := "Test-password-123!"
const GAMEPLAY_SCENE := "res://scenes/ui/gameplay_screen.tscn"
const CHALLENGE_SCENE := "res://scenes/ui/lobby_pages/challenge_page.tscn"

var _db: Node
var _suffix := str(Time.get_ticks_usec()).right(5)
var _alice: String
var _bob: String
var _alice_email: String
var _bob_email: String


func _initialize() -> void:
    create_timer(90.0).timeout.connect(func(): quit(1))
    call_deferred("_run")


func _run() -> void:
    var cache: Node = root.get_node("LocalCache")
    if not cache.session_restore_done:
        await cache.session_restore_finished
    _db = root.get_node("UserDatabase")
    _alice = "Alice" + _suffix
    _bob = "Bobby" + _suffix
    _alice_email = "giveup-alice-%s@example.invalid" % _suffix
    _bob_email = "giveup-bob-%s@example.invalid" % _suffix
    var result: Dictionary = await _db.create_user(_alice, PASSWORD, _alice_email)
    if not _expect(result.success, "Alice registration failed"):
        return
    result = await _db.create_user(_bob, PASSWORD, _bob_email)
    if not _expect(result.success, "Bob registration failed"):
        return
    result = await _db.sign_in(_alice_email, PASSWORD)
    if not _expect(result.success, "Alice sign-in failed"):
        return

    # Alice leads but Bob has the turn; giving up must still award Bob the match.
    var match_id: String = await _db.create_match(_bob, _alice, 1, 1)
    var match_data: Dictionary = await _db.get_match(match_id)
    match_data.rounds_data[0].category = "History"
    match_data.rounds_data[0].player_answers[_alice] = {
        "answered": true,
        "results": [{
            "question_data": {"question": "Question?", "correct_answer": "A", "incorrect_answers": ["B", "C", "D"]},
            "player_answer": "A",
            "was_correct": true
        }]
    }
    result = await _db.update_match(match_data)
    if not _expect(result.success, "Could not seed match"):
        return
    var screen: Node = await _open_game(match_id)
    screen.give_up_popup.visible = true
    screen._on_give_up_popup_no_pressed()
    if not _expect(not screen.give_up_popup.visible and (await _db.get_match(match_id)).status == "active", "Cancel changed the match"):
        return

    screen.give_up_popup.visible = true
    screen.match_data.match_id = "missing-match"
    await screen._on_give_up_popup_yes_pressed()
    if not _expect(screen.give_up_popup.visible and not screen._forfeit_in_progress and not screen.finish_game_popup.visible and screen.give_up_popup.get_node("%PopUpMessageLabel").text == screen.tr("GAMEPLAY_SCREEN_GIVE_UP_FAILED"), "Failure was not visible and retryable"):
        return
    screen.match_data.match_id = match_id
    screen._on_give_up_popup_yes_pressed()
    await screen._on_give_up_popup_yes_pressed()
    while screen._forfeit_in_progress:
        await process_frame
    if not _expect(screen.finish_game_popup.visible and screen.play_button.disabled and screen.winner_display.text == screen.tr("GAMEPLAY_SCREEN_WINNER_LABEL") % _bob, "Give-up did not show Bob as winner"):
        return
    await screen._on_finish_game_button_pressed()
    await create_timer(0.7).timeout
    match_data = await _db.get_match(match_id)
    if not _expect(_alice in match_data.dismissed_by, "Alice did not dismiss the match"):
        return
    result = await _db.sign_in(_bob_email, PASSWORD)
    if not _expect(result.success, "Bob sign-in failed"):
        return
    screen = await _open_game(match_id)
    if not _expect(screen.finish_game_popup.visible and screen.winner_display.text == screen.tr("GAMEPLAY_SCREEN_WINNER_LABEL") % _bob, "Bob did not see his win"):
        return
    await screen._on_finish_game_button_pressed()
    await create_timer(0.7).timeout
    if not _expect((await _db.get_match(match_id)).is_empty(), "Both dismissals did not delete the match"):
        return

    match_id = await _db.create_match(_bob, _alice, 1, 1)
    screen = await _open_game(match_id)
    if not _expect(not screen.play_button.disabled, "Own-turn match was not playable"):
        return
    await screen._on_give_up_popup_yes_pressed()
    if not _expect(screen.finish_game_popup.visible and screen.winner_display.text == screen.tr("GAMEPLAY_SCREEN_WINNER_LABEL") % _alice, "Giving up on own turn failed"):
        return
    if not _expect(await _db.delete_match(match_id), "Could not clean up own-turn match"):
        return

    # A stale question save must not overwrite an opponent's forfeiture.
    match_id = await _db.create_match(_bob, _alice, 1, 1)
    screen = await _open_game(match_id)
    var stale_match: Dictionary = screen.match_data.duplicate(true)
    result = await _db.sign_in(_alice_email, PASSWORD)
    if not _expect(result.success, "Alice sign-in failed"):
        return
    result = await _db.forfeit_match(await _db.get_match(match_id))
    if not _expect(result.success, "Opponent forfeiture failed"):
        return
    result = await _db.sign_in(_bob_email, PASSWORD)
    if not _expect(result.success, "Bob sign-in failed"):
        return
    screen.selected_category = "History"
    await screen._on_questions_ready([{"question": "stale"}])
    match_data = await _db.get_match(match_id)
    if not _expect(match_data.status == "finished" and match_data.forfeited_by == _alice and match_data.rounds_data[0].category == "" and screen.finish_game_popup.visible, "Stale question save overwrote or hid the outcome"):
        return
    screen.match_data = stale_match
    screen.current_round_results = [{
        "question_data": {"question": "Question?", "correct_answer": "A", "incorrect_answers": ["B", "C", "D"]},
        "player_answer": "A", "was_correct": true
    }]
    await screen._handle_round_completion()
    match_data = await _db.get_match(match_id)
    if not _expect(match_data.status == "finished" and not match_data.rounds_data[0].player_answers[_bob].answered and screen.finish_game_popup.visible, "Stale round save overwrote or hid the outcome"):
        return
    if not _expect(await _db.delete_match(match_id), "Could not clean up race match"):
        return

    # Random results remain accessible to both players until their own dismissal.
    result = await _db.sign_in(_alice_email, PASSWORD)
    if not _expect(result.success, "Alice sign-in failed"):
        return
    result = await _db.find_random_opponent()
    if not _expect(result.success and result.status == "searching", "Random search failed"):
        return
    result = await _db.sign_in(_bob_email, PASSWORD)
    if not _expect(result.success, "Bob sign-in failed"):
        return
    result = await _db.find_random_opponent()
    if not _expect(result.success and result.status == "matched", "Random pairing failed"):
        return
    match_id = result.match_id
    result = await _db.forfeit_match(await _db.get_match(match_id))
    if not _expect(result.success, "Random match forfeiture failed"):
        return
    result = await _db.sign_in(_alice_email, PASSWORD)
    if not _expect(result.success, "Alice sign-in failed"):
        return
    var page: Node = load(CHALLENGE_SCENE).instantiate()
    root.add_child(page)
    await process_frame
    while page._refreshing:
        await process_frame
    if not _expect(page._match_cards.has(match_id) and page._match_cards[match_id].state == 4, "Finished random match card missing"):
        return
    screen = await _open_game(match_id)
    if not _expect(screen.winner_display.text == screen.tr("GAMEPLAY_SCREEN_WINNER_LABEL") % _alice, "Random winner display incorrect"):
        return
    await screen._on_finish_game_button_pressed()
    await create_timer(0.7).timeout
    await page._refresh()
    while page._refreshing:
        await process_frame
    if not _expect(not page._match_cards.has(match_id), "Dismissed random match remained visible"):
        return
    while root.get_node("Firebase").Auth.is_busy:
        await process_frame
    result = await _db.sign_in(_bob_email, PASSWORD)
    if not _expect(result.success, "Bob sign-in failed: %s" % str(result)):
        return
    await page._refresh()
    while page._refreshing:
        await process_frame
    if not _expect(page._match_cards.has(match_id), "Opponent lost access to random result"):
        return
    screen = await _open_game(match_id)
    await screen._on_finish_game_button_pressed()
    await create_timer(0.7).timeout
    if not _expect((await _db.get_match(match_id)).is_empty(), "Random match was not deleted after both dismissals"):
        return

    # A normally completed random match also keeps a card and uses scores.
    while root.get_node("Firebase").Auth.is_busy:
        await process_frame
    result = await _db.find_random_opponent()
    if not _expect(result.success and result.status == "searching", "Second random search failed"):
        return
    result = await _db.sign_in(_alice_email, PASSWORD)
    if not _expect(result.success, "Alice sign-in failed: %s" % str(result)):
        return
    result = await _db.find_random_opponent()
    if not _expect(result.success and result.status == "matched", "Second random pairing failed"):
        return
    match_id = result.match_id
    match_data = await _db.get_match(match_id)
    var question := {"question": "Question?", "correct_answer": "A", "incorrect_answers": ["B", "C", "D"]}
    match_data.current_round = 5
    match_data.current_turn = _alice
    match_data.rounds_data[4].category = "History"
    match_data.rounds_data[4].player_answers[_bob] = {
        "answered": true, "results": [{"question_data": question, "player_answer": "B", "was_correct": false}]
    }
    result = await _db.update_match(match_data)
    if not _expect(result.success, "Could not set up normal completion"):
        return
    screen = await _open_game(match_id)
    screen.current_round_results = [{"question_data": question, "player_answer": "A", "was_correct": true}]
    await screen._handle_round_completion()
    if not _expect(screen.finish_game_popup.visible and screen.winner_display.text == screen.tr("GAMEPLAY_SCREEN_WINNER_LABEL") % _alice, "Normal match completion failed"):
        return
    await page._refresh()
    while page._refreshing:
        await process_frame
    if not _expect(page._match_cards.has(match_id) and page._match_cards[match_id].state == 4, "Normally finished random match card missing"):
        return
    screen = await _open_game(match_id)
    if not _expect(screen.winner_display.text == screen.tr("GAMEPLAY_SCREEN_WINNER_LABEL") % _alice, "Normal winner was not determined by score"):
        return
    if not _expect(await _db.delete_match(match_id), "Could not clean up normal match"):
        return
    page.queue_free()
    _db.sign_out()
    print("Gameplay give-up integration passed.")
    quit()


func _open_game(match_id: String) -> Node:
    if current_scene:
        current_scene.queue_free()
        await process_frame
    var screen: Node = load(GAMEPLAY_SCENE).instantiate()
    await screen.initialize({"match_id": match_id})
    root.add_child(screen)
    current_scene = screen
    await process_frame
    return screen


func _expect(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error(message)
    quit(1)
    return false
