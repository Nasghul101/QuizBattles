## MODIFIED Requirements

### Requirement: Isolate Development and Test Data in Firebase Emulators
Development and test runs SHALL use the Firebase Authentication, Firestore, and Cloud Functions emulators. They SHALL NOT contact production services when an emulator is unavailable or misconfigured.

Production builds (exported APKs and release binaries) SHALL use the real Firebase project endpoints and SHALL NOT attempt to connect to emulator addresses.

The runtime mode (`runtime_mode` in `project.godot`) SHALL be the single switch that selects between emulator and production targets. When set to `"emulator"` the game talks to configured local ports; when set to `"production"` it talks to the Firebase production project.

#### Scenario: Development run connects to emulators
- **WHEN** `runtime_mode` is `"emulator"` and the Authentication, Firestore, and Functions emulators are configured and running
- **THEN** all Auth, Firestore, and Functions operations reach only the configured local emulator ports

#### Scenario: Emulator is unavailable during development run
- **WHEN** `runtime_mode` is `"emulator"` and an emulator endpoint cannot be reached
- **THEN** the operation fails visibly
- **AND** no request is redirected to a production Firebase endpoint

#### Scenario: Production build connects to real Firebase
- **WHEN** `runtime_mode` is `"production"` and the app is running on a device or in an exported APK
- **THEN** all Auth, Firestore, and Functions operations reach the real Firebase project endpoints
- **AND** the app does NOT attempt to connect to any localhost or emulator address
