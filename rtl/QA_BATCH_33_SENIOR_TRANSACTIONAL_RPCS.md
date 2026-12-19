# RTL Batch 33: Transactional Senior Match RPC Draft

Status: SQL draft committed for review. Not executed.
Depends on Batch 32 foundation schema.
No Supabase project was modified.

## Included RPC drafts
1. rtl_senior_transition_match: row-locks match state, checks state_version and validates key phase transitions.
2. rtl_senior_submit_team_sheet: validates club ownership, fixture participation, 11 starters, captain, goalkeeper, approved players and unique shirt numbers.
3. rtl_senior_review_team_sheet: validates reviewer scope and sheet structure before approval.
4. rtl_senior_record_event: validates event and participant, uses client_event_id and applies goal/own-goal score once within the transaction.
5. rtl_senior_record_shootout_kick: checks match phase, approved squad, substituted-off exclusion, alternating club order and per-round player uniqueness.

## Explicit blockers found during drafting
- Pause/resume needs a paused_from_period field. Resume is deliberately rejected rather than guessing which half to resume.
- Shootout draft does not yet implement mathematically correct early-clinch logic or robust round ordering for unequal eligible-player counts. It is not tournament-certified.
- Substitution RPC is not included because active player state is not yet represented by the Batch 32 tables. The schema needs an explicit active/on-pitch state and a transactional off/on update.
- Team-sheet review needs fixture-level locking to eliminate concurrent approval races.
- Team-sheet cross-team duplicate validation occurs at review, but requires isolated concurrency tests.
- Event idempotency and score update require duplicate retry tests with simultaneous clients.

## Verification
- SQL file and report committed to the QA branch.
- No SQL was executed against Supabase.
- No application source changed.
- No database migration, policy or function deployed.
- No runtime tests performed.

## Next required work
Correct the identified state, substitution and shootout model gaps before running this SQL in a disposable QA database. Then validate function syntax, grants, RLS, concurrency and negative-role cases. Do not deploy this draft as-is.
