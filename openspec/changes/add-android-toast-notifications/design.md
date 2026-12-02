## Context

See the proposal for motivation and the `android-toast-feedback` delta for the behavioral contract. The existing inbox contains persistent, actionable in-game notifications; the in-progress offline change adds a separate connection popup and sync signals. The login screen currently logs failures, the registration screen logs several outcomes, and the matchmaking and friend-request handlers already receive result dictionaries. Google sign-in is initiated from registration.

The network monitor uses local IP addresses even on Android, which is not a backend reachability test. Its current startup check can emit an initial state transition even though the in-progress monitoring spec describes an initial baseline without a signal. Handle this mismatch at the toast integration boundary rather than changing the monitor or relying on a startup signal. The worktree also contains in-progress offline, export, and Google sign-in changes; integrate with their actual state and do not replace their behavior.

## Goals / Non-Goals

**Goals:**
- Keep presentation independent of data access and reusable across screens.
- Preserve existing UI and action semantics while delivering localized, bounded feedback.
- Use the native Android facility supported by the project's Godot 4.5+ target.

**Non-Goals:**
- Background delivery, push notifications, persisted inbox changes, notification permissions, and replacing existing dialogs.
- Changing how connectivity, authentication, synchronization, or matchmaking works.

## Decisions

### Use the built-in Android runtime bridge

Provide a small autoload feedback service with an Android-only presenter. Follow the [Godot 4.5 Android API integration example](https://docs.godotengine.org/en/4.5/tutorials/platform/android/javaclasswrapper_and_androidruntimeplugin.html#example-show-an-android-toast): obtain `AndroidRuntime` and its activity, use `JavaClassWrapper` for `android.widget.Toast`, and execute `makeText(..., LENGTH_SHORT).show()` on the Android UI thread using a runnable. Check bridge, activity and Java exceptions; log failures without affecting the originating action. Guard access so other platforms do not invoke Android APIs.

This avoids a new native plugin, binary, or Gradle dependency. A dedicated Android v2 plugin is an alternative if the built-in bridge proves unavailable, but should not be added merely to wrap this supported API.

### Emit semantic outcomes at their owners

The service accepts known message keys and a distinction between passive and explicit-action events; it translates using the active locale at request time. Connect once to the network monitor and offline queue from a long-lived owner, and emit authentication, registration, matchmaking, and friend-request outcomes at the respective screen handlers after their results are known. Do not bind to low-level Firebase errors: retries and unrelated requests would produce misleading or duplicate messages. Do not toast inbox loads, automatic session restoration, every queued answer, or every retry.

For registration, report a single full success after account creation and sign-in; if sign-in fails after creation, use a distinct partial-success message. Preserve the existing verification-email failure dialog. Google success means the Google/Firebase flow and profile loading completed, not merely that the account picker returned a token.

### Bound passive feedback and lifecycle

Track app foreground state and discard background events rather than buffering them; also verify foreground state before the UI-thread toast is displayed. Deduplicate identical passive event keys within five seconds using a monotonic clock, but never coalesce separate explicit user actions. Track an offline-sync episode independently of cooldown: emit only its first failure and reset on all-answers-synced. Screen changes must not reconnect global listeners or repeat initial offline feedback. Initialize from the monitor's current state after its initial check and suppress a startup transition duplicate regardless of the monitor's current signal behavior.

### Preserve user-facing contracts

Add concise translation keys in `localization/ui_translations.csv` for all supported locales, using generic safe messages instead of server text or credentials. Existing popups, inbox actions, logging, button states, navigation and non-Android UI remain untouched. Include a documented catalog of selected triggers so future changes can add feedback deliberately rather than broadcasting every error.

## Risks / Trade-offs

- [Local-address detection can report connectivity without internet] -> Describe detected connection only; operation failures get separate feedback.
- [Native toast display is subject to Android lifecycle, timing, and OS presentation] -> Check focus and bridge availability, log errors, and verify on a real device; toasts are supplementary, not the sole recovery mechanism.
- [Repeated sync retries and initial-state signals can flood users] -> Use episode tracking, passive-event cooldown, and a single long-lived connection.
- [Godot's runtime bridge or activity is unavailable on an exported build] -> Surface diagnostic logs and validate both debug and release export packaging; do not silently claim delivery.
- [In-progress changes may alter signals or handlers] -> Reconcile against their final implementations before applying, retaining their existing popup and retry contracts.

## Migration Plan

No persisted data migration or new Android permission is required. Add the feedback service and translations, wire the documented event sources, validate headless behavior, then export and test on Android. Roll back by removing the new service and its call sites; existing notifications and operation flows remain independent.
