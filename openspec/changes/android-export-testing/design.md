## Context

The GodotFirebase plugin reads `runtime_mode` from the `[firebase]` section of `project.godot` at startup and routes all Auth, Firestore, and Functions calls either to localhost emulator ports or to the real Firebase project URLs — no GDScript changes are required to toggle between modes. The Android build template (`android/build/`) is already in place with Gradle wrappers and plugin `.aar` files, so the custom-build export path is ready to use. The `export_presets.cfg` has two empty strings (`version/name` and `package/name`) that must be filled for the APK to be installable with meaningful metadata. All required permissions (`internet`, `access_network_state`) are already enabled. See `proposal.md` for motivation.

## Goals / Non-Goals

**Goals:**
- Produce a debug APK that connects to real Firebase and can be sideloaded on an Android test device
- Keep the emulator-mode switch (for local development) trivially reversible by editing a single line in `project.godot`
- Provide written step-by-step instructions for the parts the agent cannot automate (Firebase console, Godot editor actions, device sideload)

**Non-Goals:**
- Play Store submission — no store listing assets, release keystore, or signed release APK required
- Firebase production project creation — this is the developer's existing Firebase project; the agent does not provision or configure it
- UI or gameplay changes — no GDScript edits needed for this change
- Icon or splash screen design — placeholder/default assets are sufficient for a testing export

## Decisions

### Decision: Edit `project.godot` directly, not via a `.env` or separate config file

**Chosen:** Set `runtime_mode="production"` directly in `project.godot`'s `[firebase]` section.

**Alternatives considered:**
- `.env`-based override at export time — the GodotFirebase plugin does not read `.env` files; there is no documented mechanism to override `runtime_mode` via environment variable during Godot export.
- A separate GDScript autoload that swaps config — adds complexity with no benefit for a single-developer project doing a manual testing export.

**Rationale:** The `[firebase]` section in `project.godot` is the single authoritative source for the GodotFirebase plugin's routing decision. It is already in version control and reversible in one edit. For local development, the developer edits it back to `"emulator"` or sets up a `.env` shim — a future change can formalize that if needed.

### Decision: Use debug keystore for the testing APK

**Chosen:** Let Godot use its built-in debug keystore (`package/signed=true` with no custom keystore path set means Godot falls back to the debug key).

**Alternatives considered:**
- Release keystore — required for Play Store; not needed for sideloaded testing.

**Rationale:** Debug-signed APKs install on any device with "Unknown sources" enabled and are indistinguishable in behavior from release-signed builds for functional testing. Generating and protecting a release keystore is deferred to the Play Store submission phase.

### Decision: Keep the single-player fallback in `setup_screen.gd`

**Chosen:** Leave `setup_screen.gd`'s `else` branch (single-player direct-to-gameplay path) unchanged.

**Rationale:** The `setup-screen-logic` spec explicitly requires this path ("Single-player still transitions to gameplay" scenario). The TODO comment is advisory, not a spec violation, and the path is useful for testing gameplay without a second device. Removing it would create a spec violation without benefit for this change.

## Risks / Trade-offs

- **Emulator left off during development after apply** — once `runtime_mode="production"` is committed, any developer who forgets to revert it before running in the editor will make real Firebase calls. Mitigation: Add a comment in `project.godot` above the `runtime_mode` line reminding developers to switch back to `"emulator"` for local development.
- **Firebase production credentials not set up** — if the developer hasn't configured a Firebase production project (Auth, Firestore enabled, `google-services.json` placed in `android/build/`), the exported APK will fail to authenticate. Mitigation: The tasks doc includes explicit manual steps for this. These steps must be completed before running the Godot export.
- **Google Sign-In on Android** — the GodotGoogleSignIn plugin requires the production SHA-1 fingerprint to be registered in the Firebase console. The debug keystore SHA-1 differs from a release keystore. Mitigation: Use the debug keystore's SHA-1 for testing (documented in tasks). Google Sign-In is treated as already complete per user direction.

## Migration Plan

1. **Apply phase (automated):** Agent updates `project.godot` (`runtime_mode` → `"production"`) and fills `export_presets.cfg` (`version/name`, `package/name`).
2. **Manual phase (developer):** Configure Firebase production project, place `google-services.json`, install Android export templates in Godot, run the export.
3. **Reverting emulator mode for local dev:** Set `runtime_mode="emulator"` back in `project.godot`. No other changes required.

## Open Questions

- **Which Godot version is currently installed?** The Android export templates must match the installed Godot version exactly. If the installed templates are already the correct version, no download is needed. The tasks doc asks the developer to verify this in the Godot editor.
