## Why

Important outcomes such as failed sign-in and network problems are sometimes only logged, leaving Android players without clear feedback. Brief native toasts can surface these outcomes without interrupting play.

## What Changes

- Add foreground-only Android native toast feedback for explicit sign-in outcomes, connection changes, and selected registration, matchmaking, friend-request, and offline-answer sync outcomes.
- Translate toast text using the existing UI localization pipeline, keep messages concise and safe, and prevent repeated background retries from flooding the player.
- Preserve existing connection controls, in-game notification inbox, dialogs, navigation, and behavior on non-Android platforms.
- Exclude background or push notifications, notification permissions, and changes to connectivity detection.

## Capabilities

### New Capabilities
- `android-toast-feedback`: Native foreground toast delivery and the player-visible events that trigger it.

### Modified Capabilities

None.

## Impact

- Android integration and export packaging; a native bridge may be required.
- Authentication and registration screens, network monitoring, offline answer sync, matchmaking and friend-request UI.
- UI translations, focused automated tests, and Android-device verification.
- Coordination with the in-progress `add-offline-connection-handling` and `add-google-sign-in-registration` changes; their existing UX and behavior remain in place.
