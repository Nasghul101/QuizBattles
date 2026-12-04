# uid://offlje3jpa8l
extends Control
## Gameplay screen for quiz game
##
## Central orchestrator for round-based gameplay flow.
## Manages category selection, question fetching, answering, and result tracking.
##
## Signal Flow:
##   PlayButton → CategoryPopup → TriviaService → QuizScreen → Results → PlayButton
##
## State Flow:
##   IDLE → CATEGORY_SELECTION → LOADING_QUESTIONS → ANSWERING_QUESTIONS → ROUND_COMPLETE → IDLE

## Number of rounds to play
var num_rounds: int = 0

## Number of questions per round
var num_questions: int = 0

# Match state variables
var match_id: String = ""
var match_data: Dictionary = {}
var opponent_username: String = ""
var _initialization_failed: bool = false
var _forfeit_in_progress: bool = false
var _dismiss_in_progress: bool = false

# State variables
var current_round: int = 0  # 0 = idle, 1+ = active round
var current_question_index: int = 0
var fetched_questions: Array = []
var current_round_results: Array = []
var selected_category: String = ""

# Node references
@onready var result_container: VBoxContainer = %ResultContainer
@onready var name_p1_label: Label = %NameP1
@onready var name_p2_label: Label = %NameP2
@onready var play_button: TextureButton = %PlayButton
@onready var score_p1_label: Label = %ScoreP1
@onready var score_p2_label: Label = %ScoreP2
@onready var finish_game_popup: MarginContainer = $FinishGamePopup
@onready var winner_display: Label = %WinnerDisplay
@onready var finish_game_button: Button = %FinishGameButton
@onready var final_name_p1_label: Label = %FinalNameP1
@onready var final_name_p2_label: Label = %FinalNameP2
@onready var final_score_p1_label: Label = %FinalScoreP1
@onready var final_score_p2_label: Label = %FinalScoreP2
@onready var give_up_popup: PopUp = %GiveUpPopup

# Scene references
var result_component_scene: PackedScene = preload("res://scenes/ui/components/result_component.tscn")
@onready var category_popup: MarginContainer = %CategoryPopup
var quiz_screen: Control
var quiz_screen_scene: PackedScene = preload("res://scenes/ui/quiz_screen.tscn")

# Burst played when the player wins (created on first use)
var _outcome_burst: BurstEffect


func _ready() -> void:
    if _initialization_failed:
        Utils.navigate_to_scene("main_lobby")
        return
    
    # Connect category popup signal
    category_popup.category_selected.connect(_on_category_selected)
    
    # Instantiate quiz screen
    quiz_screen = quiz_screen_scene.instantiate()
    add_child(quiz_screen)
    quiz_screen.visible = false
    quiz_screen.question_answered.connect(_on_question_answered)
    quiz_screen.next_question_requested.connect(_on_next_question_requested)
    
    # Connect TriviaQuestionService signals
    TriviaQuestionService.questions_ready.connect(_on_questions_ready)
    
    # Connect to network status monitoring
    if NetworkStatusMonitor:
        NetworkStatusMonitor.connection_state_changed.connect(_on_connection_state_changed)
    
    # Connect FinishGameButton
    finish_game_button.pressed.connect(_on_finish_game_button_pressed)
    
    # Remove existing result components and create new ones
    _initialize_result_components()
    
    # Populate player name labels
    name_p1_label.text = UserDatabase.current_user.username
    name_p2_label.text = opponent_username
    final_name_p1_label.text = UserDatabase.current_user.username
    final_name_p2_label.text = opponent_username
    
    # Setup match state
    _update_play_button_state()
    _load_existing_match_state()
    _update_score_labels()
    
    # Recover matches where statistics were processed before the finished status was persisted.
    if match_data.get("stats_processed", false) and match_data.status != "finished":
        match_data.status = "finished"
        var saved: Dictionary = await UserDatabase.update_match(match_data)
        if not saved.get("success", false):
            push_error("Could not restore completed match status: %s" % saved.get("message", "Unknown error"))

    # If match is finished, show popup immediately
    if match_data.status == "finished":
        _show_finish_popup()
    
    # Display current configuration for debugging
    if num_rounds > 0 and num_questions > 0:
        print("Game initialized: %d rounds, %d questions" % [num_rounds, num_questions])


## Initialize result components based on num_rounds
func _initialize_result_components() -> void:
    # Skip if num_rounds not set yet (will be called again after initialize())
    if num_rounds == 0:
        return
    
    # Clear result container
    for child in result_container.get_children():
        child.queue_free()
    
    # Create num_rounds components
    for i in range(num_rounds):
        var component = result_component_scene.instantiate()
        result_container.add_child(component)
        component.initialize_empty(num_questions)
        component.set_round(i + 1)

    # Wait one frame for layout to update
    await get_tree().process_frame
    MotionPresets.enter(result_container.get_children())


## Initializes the gameplay screen with game configuration
##
## Called by TransitionManager when transitioning from friendly_battle_page.
## Stores configuration for use by future game logic.
##
## @param params: Dictionary with "match_id": String
func initialize(params: Dictionary) -> void:
    match_id = params["match_id"]
    
    # Load match data
    match_data = await UserDatabase.get_match(match_id)
    if match_data.is_empty():
        push_error("Match not found: %s" % match_id)
        _initialization_failed = true
        return
    
    # Set configuration from match
    num_rounds = match_data.config.rounds
    num_questions = match_data.config.questions
    
    # Determine opponent
    for player in match_data.players:
        if player != UserDatabase.current_user.username:
            opponent_username = player
            break
    
    # Note: _initialize_result_components() will be called from _ready()
    # after @onready variables are initialized


## Handle PlayButton press - Start category selection
func _on_play_button_pressed() -> void:
    if match_data.get("status") != "active":
        return
    var current_round_idx = match_data.current_round - 1
    var round_data = match_data.rounds_data[current_round_idx]
    
    if round_data.category == "":
        # I'm the category chooser - show selection
        var all_categories = TriviaQuestionService.get_available_categories()
        var random_categories: Array = []
        
        var used_categories: Array = []
        for r in match_data.rounds_data:
            if r.category != "":
                used_categories.append(r.category)
        var available = all_categories.filter(func(c): return not used_categories.has(c))
        if available.size() < 3:
            available = all_categories.duplicate()
        available.shuffle()
        for i in range(min(3, available.size())):
            random_categories.append(available[i])
        
        category_popup.show_categories(random_categories)
        play_button.disabled = true
    
    else:
        # Opponent already chose category - load questions directly
        selected_category = round_data.category
        fetched_questions = round_data.questions.duplicate(true)
        
        # Start quiz immediately
        current_question_index = 0
        current_round_results = []
        current_round += 1  # Track locally for display
        
        quiz_screen.visible = true
        quiz_screen.set_round_number(current_round)
        quiz_screen.load_question(fetched_questions[0])


## Handle category selection
func _on_category_selected(category_name: String) -> void:
    selected_category = category_name
    
    # Show loading state
    category_popup.show_loading()
    
    # Fetch questions from TriviaQuestionService
    print("[GameplayScreen] Requesting %d questions for category: %s" % [num_questions, category_name])
    TriviaQuestionService.fetch_questions(category_name, num_questions)


## Handle questions ready from TriviaQuestionService
func _on_questions_ready(questions: Array) -> void:
    if match_data.get("status") != "active":
        return
    print("[GameplayScreen] Received %d questions from TriviaQuestionService" % questions.size())
    
    # Validate we received questions
    if questions.is_empty():
        push_error("No questions received from TriviaQuestionService")
        play_button.disabled = false
        return
    
    # Store questions for this round (deep copy to prevent reference sharing)
    fetched_questions = questions.duplicate(true)
    
    # Log warning if we got fewer questions than requested
    if questions.size() < num_questions:
        push_warning("Received %d questions but requested %d. Using available questions." % [questions.size(), num_questions])
    
    # Store in match data
    var current_round_idx = match_data.current_round - 1
    match_data.rounds_data[current_round_idx].category = selected_category
    match_data.rounds_data[current_round_idx].questions = questions.duplicate(true)
    var saved: Dictionary = await UserDatabase.update_match(match_data)
    if not saved.get("success", false):
        push_error("Could not save selected questions: %s" % saved.get("message", "Unknown error"))
        if not await _reload_finished_match():
            play_button.disabled = false
        return
    if match_data.get("status") != "active":
        return
    
    # Hide category popup
    category_popup.hide_popup()
    
    # Initialize round state
    current_question_index = 0
    if current_round == 0:
        current_round = 1
    current_round_results.clear()
    
    # Show quiz screen with first question
    quiz_screen.visible = true
    quiz_screen.set_round_number(current_round)
    quiz_screen.load_question(fetched_questions[0])
    

## Handle question answered
func _on_question_answered(was_correct: bool, player_answer: String) -> void:
    # Get current question data (deep copy to prevent reference sharing)
    var current_question_data = fetched_questions[current_question_index].duplicate(true)
    
    # Store result with player's selected answer
    current_round_results.append({
        "question_data": current_question_data,
        "was_correct": was_correct,
        "player_answer": player_answer
    })
    
    # Queue answer to offline queue if offline
    if OfflineAnswerQueue and not NetworkStatusMonitor.is_connected:
        var answer_index = fetched_questions[current_question_index]["incorrect_answers"].find(player_answer)
        if answer_index == -1:
            answer_index = 4  # Sentinel for correct answer
        
        OfflineAnswerQueue.queue_answer(
            match_id,
            current_round,
            current_question_index,
            answer_index,
            UserDatabase.current_user.uid
        )


## Handle next question requested
func _on_next_question_requested() -> void:
    # Move to next question
    current_question_index += 1
    
    # Check if more questions remain
    if current_question_index < fetched_questions.size():
        # Load next question
        quiz_screen.load_question(fetched_questions[current_question_index])
    else:
        # All questions answered, complete the round
        await _handle_round_completion()
        

## Handle completion of current round by current player
func _handle_round_completion() -> void:
    quiz_screen.visible = false
    
    # Store my answers in match data (deep copy to prevent reference issues)
    var current_round_idx = match_data.current_round - 1
    var my_username = UserDatabase.current_user.username
    
    match_data.rounds_data[current_round_idx].player_answers[my_username].answered = true
    match_data.rounds_data[current_round_idx].player_answers[my_username].results = current_round_results.duplicate(true)
    
    # Display results for this round (both players)
    _display_round_results(current_round_idx)
    
    # Check if opponent also answered
    var opponent_answered = match_data.rounds_data[current_round_idx].player_answers[opponent_username].answered
    
    if opponent_answered:
        # Both answered - advance round
        
        # Check if more rounds remain
        if match_data.current_round < num_rounds:
            # Advance to next round
            match_data.current_round += 1
            var next_round_idx = match_data.current_round - 1
            match_data.current_turn = match_data.rounds_data[next_round_idx].category_chooser
        
        else:
            # Match complete - update statistics before finishing
            var statistics: Dictionary = await UserDatabase.update_player_statistics(match_data)
            if not statistics.get("success", false):
                push_error("Could not update match statistics: %s" % statistics.get("message", "Unknown error"))
                await _reload_finished_match()
                return
            if not await _reload_finished_match():
                push_error("Could not load the completed match %s" % match_id)
            return
    
    else:
        # Only I answered - switch turn to opponent
        match_data.current_turn = opponent_username
    
    # Save match state
    var saved: Dictionary = await UserDatabase.update_match(match_data)
    if not saved.get("success", false):
        push_error("Could not save match progress: %s" % saved.get("message", "Unknown error"))
        await _reload_finished_match()
        return
    
    # Update play button state
    _update_play_button_state()


## Update play button enabled/disabled state based on turn
func _update_play_button_state() -> void:
    if match_data.get("status") == "finished":
        play_button.disabled = true
        MotionPresets.stop_pulse(play_button)
        return
    # Check if it's my turn
    var is_my_turn = (match_data.current_turn == UserDatabase.current_user.username)
    
    # Check if I've already answered current round
    var current_round_idx = match_data.current_round - 1
    var my_answered = match_data.rounds_data[current_round_idx].player_answers.get(
        UserDatabase.current_user.username, {}
    ).get("answered", false)
    
    # Enable only if my turn AND I haven't answered yet
    play_button.disabled = not (is_my_turn and not my_answered)
    if play_button.disabled:
        MotionPresets.stop_pulse(play_button)
    else:
        MotionPresets.pulse(play_button)

    # Show thinking indicator on my buttons while I haven't played the current round
    if not my_answered and current_round_idx < result_container.get_child_count():
        result_container.get_child(current_round_idx).show_thinking()


## Display round results in result_component for both players
##
## @param round_idx: 0-based round index
func _display_round_results(round_idx: int) -> void:
    var my_username = UserDatabase.current_user.username
    var category_name = match_data.rounds_data[round_idx].category
    var p1_results = match_data.rounds_data[round_idx].player_answers[my_username].results
    var p2_results = match_data.rounds_data[round_idx].player_answers[opponent_username].results
    
    if round_idx >= result_container.get_child_count():
        push_warning("Round index out of bounds: %d" % round_idx)
        return
    
    var result_component = result_container.get_child(round_idx)
    result_component.load_result_data(category_name, p1_results, p2_results)
    
    # Reveal P2 buttons only when both players have answered; otherwise keep them hidden
    var opponent_answered = match_data.rounds_data[round_idx].player_answers[opponent_username].answered
    if opponent_answered:
        result_component.show_results()
    else:
        result_component.hide_results()
    
    _update_score_labels()


## Load and display existing match state from database
func _load_existing_match_state() -> void:
    var my_username = UserDatabase.current_user.username
    
    # Iterate through rounds and display completed results
    for round_idx in range(match_data.rounds_data.size()):
        var round_data = match_data.rounds_data[round_idx]
        
        var my_answered = round_data.player_answers[my_username].answered
        var opponent_answered = round_data.player_answers[opponent_username].answered
        
        if my_answered:
            # Load both players' results (p2 may be empty if opponent hasn't answered)
            _display_round_results(round_idx)
        elif opponent_answered:
            # Opponent answered but I haven't — show P2 buttons in hidden state only
            result_container.get_child(round_idx).hide_results()
            

func _on_back_button_pressed() -> void:
    Utils.navigate_to_scene("main_lobby")

## Calculate score from result components
##
## @param side: "p1" or "p2"
## @return int: Total number of correct answers
func _calculate_score_from_results(side: String) -> int:
    var score = 0
    for result_component in result_container.get_children():
        if result_component.is_empty:
            continue
        
        var results = result_component.stored_results_p1 if side == "p1" else result_component.stored_results_p2
        for result_data in results:
            if result_data.was_correct:
                score += 1
    
    return score


## Update score labels based on current result components
func _update_score_labels() -> void:
    var p1_score = _calculate_score_from_results("p1")
    var p2_score = _calculate_score_from_results("p2")
    
    score_p1_label.text = str(p1_score)
    score_p2_label.text = str(p2_score)
    final_score_p1_label.text = str(p1_score)
    final_score_p2_label.text = str(p2_score)


## Show finish game popup with winner determination
func _show_finish_popup() -> void:
    var p1_score = _calculate_score_from_results("p1")
    var p2_score = _calculate_score_from_results("p2")
    
    var my_username = UserDatabase.current_user.username
    var winner_text = ""
    # Outcome feedback: win = right-answer color + burst, loss = wrong-answer color, draw = draw color
    var outcome_color: Color = Utils.resolve_misc_color("Draw")
    var is_win: bool = false
    
    var forfeited_by: String = str(match_data.get("forfeited_by", ""))
    if not forfeited_by.is_empty():
        if forfeited_by != my_username and forfeited_by != opponent_username:
            push_error("Invalid forfeiting participant in match %s" % match_id)
            return
        var winner: String = opponent_username if forfeited_by == my_username else my_username
        winner_text = tr("GAMEPLAY_SCREEN_WINNER_LABEL") % winner
        is_win = winner == my_username
        outcome_color = Utils.resolve_misc_color("Right answer" if is_win else "Wrong answer")
    elif p1_score > p2_score:
        winner_text = tr("GAMEPLAY_SCREEN_WINNER_LABEL") % my_username
        is_win = true
        outcome_color = Utils.resolve_misc_color("Right answer")
    elif p2_score > p1_score:
        winner_text = tr("GAMEPLAY_SCREEN_WINNER_LABEL") % opponent_username
        outcome_color = Utils.resolve_misc_color("Wrong answer")
    else:
        winner_text = tr("COMMON_DRAW_LABEL")
    
    winner_display.text = winner_text
    winner_display.add_theme_color_override("font_color", outcome_color)
    play_button.disabled = true
    MotionPresets.stop_pulse(play_button)
    finish_game_popup.visible = true
    _play_outcome_feedback(outcome_color, is_win)


## Reveal feedback for the finished match: the result label enters, and a win also bursts.
func _play_outcome_feedback(outcome_color: Color, is_win: bool) -> void:
    MotionPresets.enter([winner_display])
    if is_win:
        if _outcome_burst == null:
            _outcome_burst = BurstEffect.new()
            _outcome_burst.particle_count = 48
            add_child(_outcome_burst)
        _outcome_burst.global_position = winner_display.global_position + winner_display.size * 0.5
        _outcome_burst.play_burst(outcome_color)


func _reload_finished_match() -> bool:
    var latest: Dictionary = await UserDatabase.get_match(match_id)
    if latest.is_empty() or latest.get("status") != "finished":
        return false

    match_data = latest
    give_up_popup.visible = false
    category_popup.hide_popup()
    quiz_screen.visible = false
    for component in result_container.get_children():
        component.initialize_empty(num_questions)
    _load_existing_match_state()
    _update_score_labels()
    _update_play_button_state()
    _show_finish_popup()
    return true


## Handle finish game button press
func _on_finish_game_button_pressed() -> void:
    if _dismiss_in_progress:
        return
    _dismiss_in_progress = true
    var my_username: String = UserDatabase.current_user.username

    for attempt in range(2):
        var latest: Dictionary = await UserDatabase.get_match(match_id)
        if latest.is_empty() or latest.get("status") != "finished":
            push_error("Could not load completed match %s for dismissal" % match_id)
            _dismiss_in_progress = false
            return
        match_data = latest
        if not match_data.has("dismissed_by"):
            match_data.dismissed_by = []
        if my_username not in match_data.dismissed_by:
            match_data.dismissed_by.append(my_username)

        var all_dismissed: bool = true
        for player in match_data.players:
            if player not in match_data.dismissed_by:
                all_dismissed = false
                break

        if all_dismissed:
            if not await UserDatabase.delete_match(match_id):
                push_error("Could not delete completed match %s" % match_id)
                _dismiss_in_progress = false
                return
        else:
            var saved: Dictionary = await UserDatabase.update_match(match_data)
            if not saved.get("success", false):
                if attempt == 0:
                    continue
                push_error("Could not save match dismissal: %s" % saved.get("message", "Unknown error"))
                _dismiss_in_progress = false
                return

        TransitionManager.change_scene("res://scenes/ui/main_lobby_screen.tscn")
        _dismiss_in_progress = false
        return


func _on_give_up_popup_no_pressed() -> void:
    if _forfeit_in_progress:
        return
    give_up_popup.visible = false
    give_up_popup.get_node("%PopUpMessageLabel").text = tr("GAMEPLAY_SCREEN_GIVE_UP_POPUP")


func _on_give_up_popup_yes_pressed() -> void:
    if _forfeit_in_progress:
        return
    _forfeit_in_progress = true
    var result: Dictionary = await UserDatabase.forfeit_match(match_data)
    if result.get("success", false) and await _reload_finished_match():
        _forfeit_in_progress = false
        return

    push_error("Could not give up match: %s" % result.get("message", "Could not load the finished match"))
    give_up_popup.get_node("%PopUpMessageLabel").text = tr("GAMEPLAY_SCREEN_GIVE_UP_FAILED")
    give_up_popup.visible = true
    _forfeit_in_progress = false


func _on_give_up_button_pressed() -> void:
    give_up_popup.visible = true


## Handle connection state changes during gameplay
func _on_connection_state_changed(is_connected: bool) -> void:
    if is_connected:
        # Attempt to sync any pending answers when connection is restored
        if OfflineAnswerQueue and not OfflineAnswerQueue._queue.is_empty():
            OfflineAnswerQueue.retry_all()
    # If offline, continue allowing gameplay - questions are pre-cached
