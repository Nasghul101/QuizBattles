## Purpose
Defines the minimum Android export preset configuration required to produce a runnable debug APK from Godot for on-device testing, covering the Gradle custom-build setup, required export preset fields, and the necessary Android permissions.

## ADDED Requirements

### Requirement: Export preset MUST specify a non-empty version name
The Android export preset SHALL specify a non-empty `version/name` string so that the exported APK carries a human-readable version label.

#### Scenario: APK exported with version name set
- **WHEN** the Android export is triggered in Godot with `version/name` set to a non-empty string (e.g. `"1.0.0"`)
- **THEN** the resulting APK carries that version name in its manifest

#### Scenario: Export preset missing version name
- **WHEN** `version/name` is an empty string in `export_presets.cfg`
- **THEN** the Godot export validator reports a warning or the produced APK carries a blank version label

---

### Requirement: Export preset MUST specify a non-empty application label
The Android export preset SHALL specify a non-empty `package/name` string so that the app displays a recognizable label on the device home screen and app drawer.

#### Scenario: APK installed with application label set
- **WHEN** the Android export is triggered with `package/name` set to a non-empty string (e.g. `"QuizBattles"`)
- **THEN** the installed app displays that label on the Android home screen and app drawer

#### Scenario: Export preset missing application label
- **WHEN** `package/name` is an empty string in `export_presets.cfg`
- **THEN** the installed app displays a blank or placeholder label on the device

---

### Requirement: Exported APK MUST include INTERNET and ACCESS_NETWORK_STATE permissions
The Android export preset SHALL enable the `INTERNET` and `ACCESS_NETWORK_STATE` permissions so that the exported app can reach Firebase Auth and Firestore endpoints at runtime.

#### Scenario: App connects to Firebase in exported build
- **WHEN** the user launches the exported APK on an Android device with network access
- **THEN** the app successfully initiates Firebase Auth and Firestore requests without a permissions error

#### Scenario: Permission flags absent from manifest
- **WHEN** `permissions/internet` or `permissions/access_network_state` is `false` in `export_presets.cfg`
- **THEN** Firebase network requests fail with a permissions or network-unreachable error at runtime

---

### Requirement: Gradle custom-build MUST be enabled for the Android export
The Android export preset SHALL use the Gradle custom-build path (`gradle_build/use_gradle_build=true`) so that the GodotGoogleSignIn and GodotFirebase Android plugins included in `android/build/libs/` are linked into the APK.

#### Scenario: APK built with Gradle custom build enabled
- **WHEN** `gradle_build/use_gradle_build` is `true` in the export preset
- **AND** the `android/build/` directory contains the Gradle project and plugin `.aar` files
- **THEN** the exported APK includes the Firebase and Google Sign-In native libraries

#### Scenario: Gradle custom build disabled
- **WHEN** `gradle_build/use_gradle_build` is `false`
- **THEN** the standard (non-custom) template is used and the Firebase/Google Sign-In `.aar` plugins are not linked, causing plugin features to be unavailable at runtime
