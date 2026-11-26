## Purpose

Provides platform-aware network connectivity detection and status change notifications to enable offline-aware UI behavior and automatic reconnection attempts.

## ADDED Requirements

### Requirement: Network status monitoring service exists
The system SHALL provide a `NetworkStatusMonitor` autoload service at `autoload/network_status_monitor.gd` that tracks the device's network connectivity state independently of Firebase connection state.

#### Scenario: Service is available as autoload
- **WHEN** the app starts
- **THEN** `NetworkStatusMonitor` is immediately available as an autoload node
- **AND** the service has started monitoring network connectivity

### Requirement: Service emits connection state change signals
The NetworkStatusMonitor SHALL emit a signal `connection_state_changed(is_connected: bool)` whenever the device's network connectivity state changes from connected to disconnected or vice versa.

#### Scenario: Connection is lost
- **WHEN** the device has network connectivity
- **AND** network connectivity is lost (wifi or mobile data disconnects)
- **THEN** `connection_state_changed.emit(false)` is emitted
- **AND** listeners receive the `false` parameter

#### Scenario: Connection is regained
- **WHEN** the device has no network connectivity
- **AND** network connectivity is regained (wifi or mobile data reconnects)
- **THEN** `connection_state_changed.emit(true)` is emitted
- **AND** listeners receive the `true` parameter

### Requirement: Service provides current connectivity status
The NetworkStatusMonitor SHALL provide a property `is_connected: bool` that returns the current network connectivity state at any time.

#### Scenario: Check status synchronously
- **WHEN** any system calls `NetworkStatusMonitor.is_connected`
- **THEN** the property returns `true` if the device has network connectivity
- **AND** returns `false` if the device has no network connectivity
- **AND** the check is instantaneous (non-blocking)

### Requirement: Service handles platform-specific connectivity checks
The service SHALL detect network availability using platform-appropriate APIs: Godot's `IP.get_local_addresses()` for basic checks, and Android native APIs for more reliable mobile connectivity detection (via GodotFirebase's native bridge if available).

#### Scenario: Android device connectivity detection
- **WHEN** running on Android
- **THEN** the service attempts to use Android native connectivity detection if available
- **AND** falls back to `IP.get_local_addresses()` if native APIs are not available
- **AND** the service starts with an initial connectivity check on `_ready()`

#### Scenario: Desktop/non-Android connectivity detection
- **WHEN** running on desktop or non-Android platform
- **THEN** the service uses `IP.get_local_addresses()` for connectivity checks

### Requirement: Service polls connectivity periodically
The service SHALL check connectivity every 3 seconds while the app has focus, and SHALL pause polling when the app loses focus to reduce battery drain.

#### Scenario: Poll while app is focused
- **WHEN** the app has user focus
- **THEN** the service checks connectivity every 3 seconds
- **AND** emits `connection_state_changed` only when state actually changes

#### Scenario: Pause polling when app loses focus
- **WHEN** the app loses user focus (e.g., user switches to another app)
- **THEN** the polling stops temporarily
- **AND** polling resumes when focus is regained
- **AND** an immediate connectivity check occurs on focus regain

### Requirement: Initial state detection
The service SHALL determine initial connectivity state on startup by running a connectivity check immediately in `_ready()`.

#### Scenario: Startup connectivity check
- **WHEN** the app starts
- **AND** NetworkStatusMonitor's `_ready()` executes
- **THEN** an immediate connectivity check is performed
- **AND** `is_connected` property is set to current state
- **AND** `connection_state_changed` is NOT emitted for the initial state (baseline only)
