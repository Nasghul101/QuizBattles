> **Legend:** Tasks marked 🤖 are performed by the agent during `/openspec-apply`. Tasks marked 👤 must be completed manually by you before or after apply — exact steps are written out inline.

## 1. Automated Changes (Agent)

- [ ] 1.1 🤖 In `project.godot`, change `runtime_mode="emulator"` to `runtime_mode="production"` in the `[firebase]` section, and add a comment above it reading `# Change to "emulator" to run against the local Firebase Emulator Suite for development`. Verify: open `project.godot` and confirm the `[firebase]` section reads `runtime_mode="production"` with the comment present and no emulator-related lines remain active (emulator host/port lines may remain as comments or be removed).

- [ ] 1.2 🤖 In `export_presets.cfg`, set `version/name="1.0.0"` (currently an empty string). Verify: search `export_presets.cfg` for `version/name` and confirm its value is `"1.0.0"`.

- [ ] 1.3 🤖 In `export_presets.cfg`, set `package/name="QuizBattles"` (currently an empty string). Verify: search `export_presets.cfg` for `package/name=` and confirm its value is `"QuizBattles"`.

## 2. Firebase Production Setup (Manual — YOU)

> Complete these steps **before** running the Godot export. The APK cannot authenticate without a configured Firebase production project and credentials.

- [x] 2.1 👤 **Verify or create the Firebase production project.**
  1. Go to https://console.firebase.google.com/
  2. If you already have a project for QuizBattles (not `demo-quizbattles`), use that — open it and continue to step 2.2.
  3. If not, click **Add project**, name it (e.g. `quizbattles`), follow the wizard, and wait for creation to complete.
  - Verify: the project appears in your Firebase console and its Project ID is not prefixed with `demo-`.

- [x] 2.2 👤 **Enable Email/Password authentication.**
  1. In the Firebase console, open your project → **Build → Authentication → Sign-in method**.
  2. Click **Email/Password**, toggle **Enable**, and click **Save**.
  - Verify: Email/Password shows as **Enabled** in the Sign-in providers list.

- [x] 2.3 👤 **Enable Firestore Database.**
  1. In the Firebase console → **Build → Firestore Database → Create database**.
  2. Choose **Start in production mode** (the existing security rules in `firestore.rules` will be deployed in step 2.5).
  3. Select a region (e.g. `europe-west1`) and click **Enable**.
  - Verify: Firestore shows an empty database in the console.

- [x] 2.4 👤 **Download `google-services.json` and place it in `android/build/`.**
  1. In the Firebase console → **Project settings (gear icon) → General → Your apps**.
  2. If no Android app is registered: click **Add app → Android**, enter package name `com.quizbattles`, register, and download the file.
  3. If the app is already registered: click the **google-services.json** download button next to the existing Android app.
  4. Move the downloaded file to: `c:\Ich hasse Windows\Godot\Projects\Quizbattles\android\build\google-services.json`
  - Verify: the file exists at that path and contains your project's `project_id` (not `demo-quizbattles`).

- [x] 2.5 👤 **Deploy Firestore security rules and Cloud Functions to production.**
  1. Open a terminal in the project root: `c:\Ich hasse Windows\Godot\Projects\Quizbattles`
  2. If you haven't logged in to Firebase CLI: run `firebase login`
  3. Run: `firebase use <your-project-id>` (replace with the Project ID from step 2.1)
  4. Deploy rules: `firebase deploy --only firestore:rules`
  5. Deploy functions: `firebase deploy --only functions`
  - Verify: both commands complete without errors. Check the Firebase console → Firestore → Rules and Functions to confirm the latest versions are live.

- [x] 2.6 👤 **Register the debug keystore SHA-1 in Firebase (required for Google Sign-In).**
  1. Find your debug keystore. On Windows it is typically at `C:\Users\<YourName>\.android\debug.keystore`
  2. Run the following to get the SHA-1:
     ```
     keytool -list -v -keystore C:\Users\<YourName>\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
     ```
  3. Copy the **SHA-1** fingerprint from the output.
  4. In the Firebase console → **Project settings → General → Your apps → Android app → Add fingerprint**, paste the SHA-1 and click **Save**.
  - Verify: the SHA-1 appears in the fingerprint list for the Android app in Firebase.

## 3. Godot Editor Setup (Manual — YOU)

> These steps are performed inside the Godot editor. Complete them after the agent apply and Firebase setup.

- [x] 3.1 👤 **Verify Android export templates are installed.**
  1. Open the project in the Godot editor.
  2. Go to **Editor → Manage Export Templates**.
  3. Check that templates for your current Godot version are installed (shown as "Installed" next to the version number).
  4. If not installed: click **Download and Install** next to the correct version and wait for the download to finish.
  - Verify: the Export Templates dialog shows your Godot version as installed.

- [x] 3.2 👤 **Verify or install the Android build template in the project.**
  1. In Godot, go to **Project → Install Android Build Template**.
  2. If the option is greyed out or the dialog says templates are already installed, the `android/build/` directory (which already exists) is up to date — no action needed.
  3. If prompted, confirm the installation.
  - Verify: `android/build/` exists and `android/.build_version` matches your Godot version.

- [x] 3.3 👤 **Configure the Android export preset in Godot.**
  1. In Godot, go to **Project → Export…**
  2. Select the **Android** preset.
  3. Under **Package**, confirm:
     - **Unique Name** is `com.quizbattles`
     - **Name** is `QuizBattles` (should now be filled from the agent's change to `export_presets.cfg`)
  4. Under **Version**, confirm **Name** is `1.0.0` (should now be filled by the agent).
  5. Under **Keystore**, leave **Debug Keystore** fields blank to use Godot's built-in debug key.
  6. Under **Architectures**, confirm **arm64-v8a** is checked (already set in `export_presets.cfg`).
  - Verify: no red error indicators appear in the export dialog for the Android preset.

## 4. Export the APK (Manual — YOU)

- [x] 4.1 👤 **Export the debug APK.**
  1. In Godot, go to **Project → Export… → Android preset**.
  2. Click **Export Project** (not "Export PCK/ZIP").
  3. In the file dialog, choose a location to save (e.g. Desktop or a `builds/` folder in the project).
  4. Ensure the **Debug** option is selected (not Release).
  5. Click **Save** and wait for the export to complete.
  - Verify: a `.apk` file is created at the chosen location with no export errors in the Godot Output panel.

- [x] 4.2 👤 **Sideload the APK on an Android device.**
  1. On your Android test device, go to **Settings → Security** (or **Apps → Special app access**) and enable **Install unknown apps** for your file manager or ADB.
  2. Transfer the APK to the device (via USB, cloud storage, or ADB: `adb install QuizBattles.apk`).
  3. Install the APK.
  - Verify: the app icon appears on the home screen or app drawer with the label "QuizBattles".

## 5. On-Device Verification (Manual — YOU)

- [ ] 5.1 👤 **Verify Firebase Auth works on device.**
  1. Launch QuizBattles on the Android device.
  2. Register a new account with a valid email and password.
  3. Confirm the account appears in the Firebase console → **Authentication → Users**.
  - Verify: registration completes without errors and the user appears in Firebase Auth.

- [ ] 5.2 👤 **Verify Firestore connectivity on device.**
  1. After registering, check the Firebase console → **Firestore → users** collection.
  2. Confirm a user document was created with the correct username and default avatar path.
  - Verify: user document exists in the `users` collection with expected fields.

- [ ] 5.3 👤 **Verify basic gameplay loop on device.**
  1. From the lobby, start a single-player game (no invite needed).
  2. Complete at least one round of questions.
  3. Confirm questions load, answers register, and the result screen appears.
  - Verify: no crashes or Firebase errors appear during a single-player round.
