## Context

The existing Yes signal reaches an empty handler. The gameplay finish popup compares displayed scores, while `processMatchStatistics` reads Firestore and atomically updates the profiles and the match from answer scores. Client match updates replace the entire document. See the proposal and specification deltas for the requested behavior.

The multiplayer spec still describes JSON storage; the current UserDatabase spec, implementation, and emulator documentation use Firebase. This design follows the current Firebase path.

## Goals / Non-Goals

**Goals:**
- Keep the result, statistics, and both players' views consistent across retries and competing writes.
- Preserve existing normal completion, recorded answers, and finished-match dismissal.

**Non-Goals:**
- Redesigning the existing confirmation or result UI, changing scoring, or inventing answers for unfinished rounds.
- General redesign of matchmaking, match synchronization, or existing unrelated security rules.

## Decisions

1. **Finalize forfeits in an authenticated backend transaction.** Add a give-up operation that reads the authoritative match and profiles, verifies the caller is one of the two participants, derives the other participant as winner, and commits the forfeiture marker, `finished` status, processed flag, and statistics together. Reuse the existing statistics calculation/update logic, selecting the non-forfeiting player instead of the score winner. Count only answers already stored in the match. On an already finalized match, do not change the result or statistics; return enough state for the client to reload the committed result. Firestore transaction retries serialize competing normal completion and give-up attempts; whichever commits first determines the outcome.

   Alternative: write a winner from the client and then invoke the existing statistics function. This exposes an inconsistent intermediate state, accepts a caller-selected winner, and can compute the wrong result or duplicate updates after a failure.

2. **Represent forfeiture explicitly.** Persist a backend-written `forfeited_by` participant identifier on forfeited matches and derive the winner from the other participant. An absent marker means an existing or normally completed match uses its existing score-based behavior. Never change recorded answers to manufacture a score.

   Alternative: infer the winner from scores or unplayed questions. This fails when the player giving up is ahead or the score is tied.

3. **Protect terminal state against stale client writes.** Adjust match rules and the necessary match update call sites so clients cannot create or alter the forfeiture marker, reopen or overwrite a finished match, or change its result. Allow the existing dismissal update and deletion flow to continue. Handle rejected stale updates by reloading the authoritative match and showing the finished result instead of saving over it. This includes in-flight question and round saves that race the backend transaction.

   Alternative: rely on a client-side reload before saving. A second client can finalize the match between the read and write, so this is insufficient.

4. **Use the existing UI and finish flow.** On Yes, prevent duplicate submissions while awaiting the backend, then reload the committed match and show the finish popup with the forfeiture winner. On failure surface the error and permit retry or cancellation; No remains unchanged. On opening a forfeited match, resolve the winner from the persisted marker rather than displayed scores. Disable play for finished matches. Preserve score-based display for legacy and normally completed matches.

5. **Keep finished random matches accessible.** The current challenge page removes finished match cards, contradicting the requirement for both participants to reopen the result. Keep cards for all finished random matches until each player dismisses them, and show a finished state instead of a turn. This also covers normally completed random matches as requested.

   Alternative: retain only forfeited matches. That would leave normally finished random matches inaccessible and create inconsistent result handling.

## Risks / Trade-offs

- **[Stale active clients]** They can attempt whole-document writes after forfeiture. → Enforce terminal-state protections in rules and reload after rejected writes; retain dismissal behavior.
- **[Older app versions]** They do not understand the forfeiture marker and can display a score-based winner. → Deploy backend and rules before the updated client and coordinate client rollout; older clients cannot reliably display the new outcome without an update.
- **[Interrupted or duplicated requests]** A response can be lost after the backend commits. → Reload the authoritative result on retry and rely on transactional idempotence; never infer success from a failed request.
- **[Legacy completed matches]** They lack the marker. → Preserve the existing score-based result path.

## Migration Plan

Deploy the backend and compatible Firestore rules, then the updated client. No backfill is required for existing matches. Verify emulator tests and two-player behavior before release. If rolling back the client, existing forfeiture records remain valid in Firestore but older clients cannot present their winner reliably; retain the backend/rule protections until all forfeited matches are dismissed or an updated client is available.
