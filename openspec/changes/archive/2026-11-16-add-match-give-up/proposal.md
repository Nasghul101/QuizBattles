## Why

The gameplay screen already has a give-up confirmation, but confirming it does nothing. Players need a way to end an active duel and award the opponent the win even when the current scores favor the player giving up.

## What Changes

- Connect the existing confirmation behavior to a persisted match-forfeit operation without redesigning the UI.
- Finish the match with the opponent as winner, independent of scores, and show that result to both players using the existing finish and dismissal flow.
- Count the result as a win for the opponent and a loss for the player who gives up, using the existing match-statistics semantics.
- Preserve ordinary score-based results for matches completed normally and handle failures and competing completion attempts safely.
- Keep all finished random-opponent matches accessible until each player dismisses them.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `gameplay-screen-initialization`: Handle the existing give-up confirmation and display the persisted winner on a forfeited match.
- `multiplayer-match-system`: Persist and protect the final result of a forfeited match.
- `local-user-database`: Apply statistics for forfeits according to the declared winner.
- `random-opponent-display-component`: Keep finished match cards available for each player until dismissal.

## Impact

- Gameplay screen and existing popup signal handlers.
- Challenge page and random-opponent match cards.
- Firestore match writes and rules, Firebase Cloud Functions, and UserDatabase's match/statistics integration.
- Focused Godot and Firebase emulator tests and relevant emulator documentation.
- The multiplayer spec still describes legacy JSON storage, while the current UserDatabase spec and implementation use Firestore; this change targets the current Firebase architecture rather than restoring local storage.
