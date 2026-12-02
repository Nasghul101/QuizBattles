# Android toast feedback

The app shows brief native Android toasts while it is in the foreground. They are separate from the persistent in-game notification inbox and the connection popup, which retain their existing actions and retry controls. Toasts are not push or system-tray notifications and do not require notification permission.

Toasts cover explicit email and Google sign-in outcomes, email account creation and password mismatch, detected connection loss and recovery, queued-answer sync failure and completion, failed opponent searches, and friend-request results. Automatic session restoration and individual sync retries do not each produce a toast. Repeated passive events are coalesced for five seconds; sync failures are reported once per pending sync episode. Events while backgrounded are discarded.

The network monitor currently detects local network addresses, not confirmed internet or Firebase reachability. Native delivery uses Godot's `AndroidRuntime` and `JavaClassWrapper` on the Android UI thread; bridge and delivery failures are logged. Other platforms keep their existing UI. Messages use the selected English, German, or Traditional Chinese UI locale and do not include backend error details.

## Automated checks

The focused tests run in a disposable, isolated Godot project with mock services, rather than loading the player's Firebase session:

```powershell
$fixture = Join-Path $env:TEMP ("quizbattles-toast-tests-" + [guid]::NewGuid().ToString("N"))
.\tools\run_toast_tests.ps1 -Godot "Godot_v4.7.2-stable_win64_console.exe" -FixturePath $fixture
```

Replace the Godot executable with the console executable for the installed editor. The fixture path must not already exist. The script prints its location and leaves it for inspection; remove that specific fixture directory when finished. Warnings and errors for deliberately failed mock operations are expected; both test suites must report success.

## Android device checks

Export and install a debug APK with the existing Android preset and appropriate Firebase configuration. On a device, check:

1. Successful and failed email login, password mismatch, email account creation, and Google sign-in success and failure. Confirm each result has the right toast and navigation remains unchanged.
2. Disconnect and reconnect the device while the app is open. Confirm connection toasts appear and the existing connection popup and controls still work.
3. Queue answers offline, reconnect, and exercise a failed sync followed by recovery. Confirm retries do not repeatedly toast and successful completion does.
4. Trigger a failed opponent search and successful and failed friend requests; confirm the messages match the results.
5. Switch UI language to German and Traditional Chinese and repeat representative events. Background the app during an event and confirm it is not replayed after return.

Also export a release build using the project's configured signing setup and confirm the native bridge is present. Android may vary toast styling and duration by OS version.
