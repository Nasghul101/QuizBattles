# uid://caiyu3bea5dhy
extends Node
## Network Connectivity Monitor
##
## Provides platform-aware network connectivity detection and status change notifications.
## Emits signals when device connection state changes (connected/disconnected).
## Works independently of Firebase connection state for use by any offline-aware system.

signal connection_state_changed(is_connected: bool)

var is_connected: bool = false

var _timer: Timer
var _last_known_state: bool = false
var _polling_enabled: bool = true


func _ready() -> void:
    # Initial connectivity check
    _check_connectivity()
    _last_known_state = is_connected
    
    # Setup polling timer
    _timer = Timer.new()
    _timer.wait_time = 3.0
    _timer.timeout.connect(_on_timer_timeout)
    add_child(_timer)
    _timer.start()


func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        _polling_enabled = false
        _timer.stop()
    elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
        _polling_enabled = true
        _timer.stop()
        # Immediate check on focus regain
        _check_connectivity()
        _timer.start()


func _on_timer_timeout() -> void:
    _check_connectivity()


func _check_connectivity() -> void:
    var current_state: bool = _is_device_connected()
    
    # Only emit signal if state actually changed
    if current_state != _last_known_state:
        _last_known_state = current_state
        is_connected = current_state
        connection_state_changed.emit(is_connected)
    else:
        # Update is_connected even if no change (for property reads between state changes)
        is_connected = current_state


func _is_device_connected() -> bool:
    # Try Android native connectivity detection first if available
    if OS.get_name() == "Android":
        return _check_android_connectivity()
    
    # Fallback: check for local addresses
    return _has_local_addresses()


func _check_android_connectivity() -> bool:
    # Try to use Android native connectivity if available
    # For now, fallback to IP check; can be extended with native bridge
    return _has_local_addresses()


func _has_local_addresses() -> bool:
    var addresses: PackedStringArray = IP.get_local_addresses()
    # Filter out loopback; real connection means at least one non-loopback address
    for addr: String in addresses:
        if addr != "127.0.0.1" and not addr.begins_with("::1"):
            return true
    return false
