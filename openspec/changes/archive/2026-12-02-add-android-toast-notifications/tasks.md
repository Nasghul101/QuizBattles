## 1. Toast Delivery and Localization

- [x] 1.1 Add a long-lived feedback service with a guarded Android presenter using `AndroidRuntime`, `JavaClassWrapper`, and the Android UI thread; verify a missing bridge or activity is logged and non-Android calls do not show UI or fail.
- [x] 1.2 Implement foreground-only delivery, passive-event five-second coalescing, and separate explicit-action results; verify background events are discarded, repeated passive events coalesce, and two user actions each request feedback.
- [x] 1.3 Add concise, safe toast translation keys for English, German, and Traditional Chinese; verify all selected keys resolve in each locale and contain no raw backend details.

## 2. Connect Event Sources

- [x] 2.1 Wire explicit email login and email/Google registration outcomes, including password mismatch and account-created/sign-in-failed partial success; verify success, failure, and partial success each request exactly the appropriate toast without changing navigation or session restoration.
- [x] 2.2 Connect once to the network monitor, handle its initial offline baseline without duplicate screen-level feedback, and report later connectivity transitions; verify startup offline, loss, restoration, and screen changes against both existing monitor code and its in-progress spec.
- [x] 2.3 Connect offline answer synchronization failure and completion, reporting only the first failure per pending episode and resetting after completion; verify retries do not spam and existing retry and popup behavior remain unchanged.
- [x] 2.4 Add outcome feedback for failed random-opponent searches and successful or failed friend requests; verify messages match returned results and existing workflows remain intact.

## 3. Verification and Documentation

- [x] 3.1 Add focused automated tests using available project test tooling for platform and focus gating, native-delivery failures, localization, cooldown, startup deduplication, sync episodes, and action outcome mapping; run the targeted tests and verify they pass. Respect any existing worktree deletions rather than restoring them.
- [x] 3.2 Run the available Godot headless import or parse check and relevant existing tests that remain available; verify no newly introduced parse errors or regressions, and report any unavailable test infrastructure.
- [x] 3.3 Document supported toast triggers, foreground-only limitations, the Android bridge, and device verification steps; verify documentation distinguishes these toasts from the existing notification inbox and connection popup.
- [x] 3.4 Export debug and release Android builds using the existing Gradle configuration; verify the Android runtime bridge is packaged without new notification permissions and build failures are reported.
- [x] 3.5 On an Android device, verify actual native toasts for successful and failed login, registration outcomes, connectivity loss and recovery, sync retry/completion, matchmaking and friend-request outcomes, and locale changes; confirm no replay after backgrounding and that existing popup controls remain usable.
