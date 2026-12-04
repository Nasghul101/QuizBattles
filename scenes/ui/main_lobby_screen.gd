# uid://b11jdqaf8o7sv
extends Control
## Main Lobby Screen
##
## Entry point screen that provides access to game features and account management.
## Conditionally navigates to account screens based on user login state.
## Supports multi-page navigation with swipe gestures and bottom navigation buttons.
## Displays and manages notifications with visual indicators.

## Token (section "states" in color_codes.json) for the notifications button when unread notifications exist
@export var notification_indicator_token: String = "Unread notification"

signal initial_load_finished

## Reference to the container holding page content
@onready var page_clip_container: PageClipContainer = %PageClipContainer
@onready var navigation_bar: PanelContainer = %NavigationBar
@onready var notifications_button: TextureButton = %NotificationsButton
@onready var notifications_popup: NotificationsPopUp = %NotificationsPopUp
@onready var page_name: Label = %PageName
@onready var pages_container: HBoxContainer = %PagesContainer
## Connection status popup instance
var _connection_popup: Control = null

## Current page tracking
var current_page: int = 0
var initial_load_done: bool = false
var _preparing_startup: bool = false


func prepare_for_startup() -> void:
    _preparing_startup = true


func _ready() -> void:
    if _preparing_startup:
        page_clip_container.set_process_input(false)
    if not LocalCache.session_restore_done:
        await LocalCache.session_restore_finished

    # Connect to network status monitoring
    if NetworkStatusMonitor:
        NetworkStatusMonitor.connection_state_changed.connect(_on_connection_state_changed)
        # Initial state check
        if not NetworkStatusMonitor.is_connected:
            _on_connection_state_changed(false)

    # The lobby wires the notification sources to the pop-up, which manages the list itself
    notifications_popup.unread_changed.connect(_on_notifications_unread_changed)
    GlobalSignalBus.notification_received.connect(notifications_popup.add_received_notification)
    GlobalSignalBus.notifications_changed.connect(notifications_popup.apply_notification_changes)

    await notifications_popup.load_notifications()
    if not is_inside_tree():
        return

    # Set initial page name
    _update_page_name(current_page)
    
    if not page_clip_container.is_initialized:
        await page_clip_container.initialized
    if not is_inside_tree():
        return
    current_page = Utils.last_lobby_page
    page_clip_container.current_page = current_page
    page_clip_container.animate_to_page(current_page, not _preparing_startup)
    _update_page_indicator(current_page, not _preparing_startup)
    _update_page_name(current_page)

    await notifications_popup.refresh_email_reminder()
    if not is_inside_tree():
        return

    for page_name_to_load: String in ["ChallengePage", "FriendlyBattlePage", "SocialsPage"]:
        var page = pages_container.get_node(page_name_to_load)
        if not page.initial_load_done:
            await page.initial_load_finished
            if not is_inside_tree():
                return
    initial_load_done = true
    initial_load_finished.emit()


func finish_startup() -> void:
    page_clip_container.set_process_input(true)
    _preparing_startup = false


func _on_page_clip_container_swipe_requested(target_page: int) -> void:
    current_page = target_page
    Utils.last_lobby_page = current_page
    page_clip_container.current_page = current_page
    _update_page_indicator(current_page)
    _update_page_name(current_page)


## Update bottom navigation buttons to reflect current page
func _update_page_indicator(page_index: int, animated: bool = true) -> void:
    navigation_bar.set_active_button(page_index, animated)


## Handle NavigationBar page change
func _on_navigation_bar_page_changed(index: int) -> void:
    current_page = index
    Utils.last_lobby_page = current_page
    page_clip_container.current_page = current_page
    page_clip_container.animate_to_page(current_page)
    _update_page_indicator(current_page)
    _update_page_name(current_page)


## Handle AccountButton press with conditional navigation based on login state
func _update_page_name(page_index: int) -> void:
    match page_index:
        0:
            page_name.text = tr("MAIN_LOBBY_PAGE_NAME_CHALLENGE")
        1:
            page_name.text = tr("MAIN_LOBBY_PAGE_NAME_SHOP")
        2:
            page_name.text = tr("MAIN_LOBBY_PAGE_NAME_FRIENDLY_BATTLE")
        3:
            page_name.text = tr("MAIN_LOBBY_PAGE_NAME_SOCIALS")
        _:
            page_name.text = ""

func _on_account_button_pressed() -> void:
    if UserDatabase.is_signed_in():
        # User is logged in - navigate to account management
        Utils.navigate_to_scene("account_management")
    else:
        # User is not logged in - navigate to register/login
        Utils.navigate_to_scene("register_login")


## Highlight the notifications button (and pulse it at Full effects) while something is unread
func _on_notifications_unread_changed(has_unread: bool) -> void:
    notifications_button.modulate = Utils.resolve_token("states", notification_indicator_token) if has_unread else Color.WHITE
    if has_unread:
        MotionPresets.pulse(notifications_button)
    else:
        MotionPresets.stop_pulse(notifications_button)


## Handle connection state changes
func _on_connection_state_changed(is_connected: bool) -> void:
    if is_connected:
        # Reconnected - hide popup and re-enable buttons
        if _connection_popup:
            _connection_popup.hide_popup()
        _enable_game_start_buttons(true)
    else:
        # Lost connection - show popup and disable buttons
        _enable_game_start_buttons(false)
        if not _connection_popup:
            _connection_popup = preload("res://scenes/ui/components/connection_status_popup.tscn").instantiate()
            add_child(_connection_popup)
        _connection_popup.show_popup()


## Enable or disable game-start buttons based on connection status
func _enable_game_start_buttons(enable: bool) -> void:
    for page_node: Control in pages_container.get_children():
        if page_node.has_method("set_offline_mode"):
            page_node.set_offline_mode(not enable)
