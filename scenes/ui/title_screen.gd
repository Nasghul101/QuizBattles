# uid://7r7bu8e2csjs
extends Control
## Title Screen with Loading Progress
##
## Manages app startup initialization and displays loading progress while:
## - Restoring Firebase Auth session
## - Checking user login status
## - Loading initial data (friends, matches, notifications)
## - Navigating to appropriate screen based on auth state

@onready var progress_bar: ProgressBar = %ProgressBar

signal progress_animation_finished

const PROGRESS_SPEED: float = 50.0
const MAIN_LOBBY_SCENE: PackedScene = preload("res://scenes/ui/main_lobby_screen.tscn")
var _target_progress: int = 50


func _ready() -> void:
    progress_bar.value = 0
    await _initialize_and_navigate()


func _process(delta: float) -> void:
    progress_bar.value = move_toward(
        progress_bar.value, float(_target_progress), PROGRESS_SPEED * delta
    )
    if _target_progress == 100 and progress_bar.value >= 100.0:
        set_process(false)
        progress_animation_finished.emit()


## Main initialization flow
func _initialize_and_navigate() -> void:
    # Session restoration (65%)
    if not LocalCache.session_restore_done:
        await LocalCache.session_restore_finished
    _update_progress(65)
    print("TitleScreen: Session restore finished")

    # Auth status (75%)
    var is_signed_in: bool = UserDatabase.is_signed_in()
    _update_progress(75)
    print("TitleScreen: Auth check complete - signed_in=%s" % is_signed_in)

    # Baseline data, when required (90%)
    if is_signed_in:
        if not LiveUpdateService._baseline_ready:
            await LiveUpdateService.baseline_data_ready
        print("TitleScreen: LiveUpdateService baseline data ready")
    _update_progress(90)

    var lobby
    if is_signed_in:
        await get_tree().process_frame
        lobby = MAIN_LOBBY_SCENE.instantiate()
        lobby.prepare_for_startup()
        get_tree().root.add_child(lobby)
        get_tree().root.move_child(lobby, get_index())
        if not lobby.initial_load_done:
            await lobby.initial_load_finished

    # Complete the animation before navigating.
    _update_progress(100)
    await progress_animation_finished
    print("TitleScreen: Initialization complete, navigating to next screen")

    # Navigate to appropriate screen
    if is_signed_in:
        TransitionManager.change_to_preloaded_lobby(lobby)
    else:
        TransitionManager.change_scene("res://scenes/ui/account_ui/register_login_screen.tscn")


## Update the progress target without interrupting initialization.
func _update_progress(value: int) -> void:
    _target_progress = clampi(value, 0, 100)
    print("TitleScreen: Progress target = %d%%" % _target_progress)
