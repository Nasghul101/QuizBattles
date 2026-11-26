## 1. Authoritative match outcome

- [x] 1.1 Extend the Firebase match-statistics transaction with an authenticated give-up operation that derives the forfeiting participant, commits `forfeited_by`, finished status, and both profiles atomically, and preserves normal score-based completion; verify with function emulator tests for tied and leading forfeiting players.
- [x] 1.2 Cover retained answers, category statistics, win/loss/streak/friend statistics, authorization, retries, failed transactions, and competing normal completion or forfeiture in focused function emulator tests; verify `npm run test:functions` passes.
- [x] 1.3 Protect the forfeiture marker and finished outcome from client creation, alteration, or stale overwrites while preserving valid dismissal and normal active-match updates; verify focused Firestore rules tests with `npm run test:rules`.

## 2. Gameplay integration

- [x] 2.1 Add a UserDatabase operation for the backend give-up request with explicit error and already-finalized handling; verify the Firebase integration test exercises success and failure.
- [x] 2.2 Implement the existing Yes handler with duplicate-submission protection, authoritative reload, failure recovery, and unchanged No behavior; verify focused gameplay checks for confirm, cancel, retry, and giving up on either turn.
- [x] 2.3 Display the persisted forfeiture winner for both participants, disable play when finished, and retain score-based outcomes for legacy and normally completed matches; verify focused gameplay checks including a higher-scoring forfeiting player.
- [x] 2.4 Handle stale in-flight question and round saves by reloading a finished match rather than overwriting it, and preserve per-player dismissal; verify a two-client race and dismissal test.
- [x] 2.5 Keep all finished random match cards on the challenge page until the current player dismisses them, with a finished rather than turn state; verify both players can open and independently dismiss a finished random match.

## 3. Integration and documentation

- [x] 3.1 Run the relevant Firebase emulator tests and Godot integration checks, including `npm run test:user-database`, and verify normal completion and both match modes still work.
- [x] 3.2 Update the Firebase emulator documentation with the give-up operation and add a two-player smoke check; verify both players see the same winner and can independently dismiss the match.
