## Why

The QuizBattles project is feature-complete enough for a first on-device testing pass, but `project.godot` still points the Firebase plugin at the local emulator suite (`runtime_mode="emulator"`), and the Android export preset is missing a version name and application label — two gaps that prevent producing a runnable APK. Generating a debug APK now lets real-device testing begin and surfaces any mobile-specific issues before the Play Store submission phase.

## What Changes

- **Switch Firebase runtime mode to production** — update `project.godot` from `runtime_mode="emulator"` to `runtime_mode="production"` so the exported app reaches real Firebase services instead of the local emulator.
- **Complete Android export preset** — populate `version/name` and `package/name` fields in `export_presets.cfg`; both are currently empty strings.
- **Provide user-facing instructions** for the remaining manual steps: Firebase production project setup, production credentials configuration, and running the actual Godot export.

**Already resolved since the PRE-RELEASE-READINESS-REPORT (Nov 5):**
- Blocker 2 (Android build templates missing) — `android/build/` now contains a complete Gradle project with `.aar` libraries. No action needed.
- High-2 (Account deletion workflow) — implemented and archived (`implement-account-deletion`).

**Out of scope for this change (treat as done per user direction):**
- Google Sign-In production verification (`add-google-sign-in-registration`)
- Offline connection handling (`add-offline-connection-handling`)

## Capabilities

### New Capabilities

- `android-export-configuration`: Documents the Android export preset requirements, the required Gradle custom-build setup, and the minimum viable fields for a debug APK export from Godot.

### Modified Capabilities

- `local-user-database`: The existing requirement "Development and test runs SHALL use the Firebase emulators" must be extended to describe the production runtime mode used in exported builds. The spec does not currently have a requirement for the production path — only the emulator path.

## Impact

- **`project.godot`** — single field change: `runtime_mode="emulator"` → `runtime_mode="production"`. Removes emulator host, port, and project ID references for the production export; a separate `.env`-based or editor-toggle approach can re-enable emulator mode for local development.
- **`export_presets.cfg`** — two empty string fields populated: `version/name` and `package/name`. All permissions (`internet`, `access_network_state`) are already correctly set.
- **Firebase** — exported app will contact real Firebase Auth and Firestore endpoints. Firebase production project must be set up and credentials configured before testing.
- **No GDScript changes required** — `setup_screen.gd` single-player fallback is spec-compliant and does not block export. `duel_page.gd` test code (alice_test/bob_test) no longer exists in the codebase.
- **No Play Store assets required** — debug APK signing uses Godot's built-in debug keystore; store listing assets, release keystore, and store descriptions are deferred to the Play Store submission phase.
