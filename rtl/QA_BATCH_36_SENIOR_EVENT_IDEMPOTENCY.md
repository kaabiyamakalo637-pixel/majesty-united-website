# RTL Batch 36: Senior Event Idempotency Correction

Status: SQL correction committed to QA branch. Not executed.

## Correction
The previous event RPC checked fixture phase and player payload before looking up the idempotency key. This made a legitimate network retry fail after the match moved to another phase.

The replacement function:
- Locks the fixture row to serialize event writes.
- Looks up the client event key before checking whether new events are accepted.
- Returns the original event for an identical retry, including after full-time.
- Rejects reuse of the same key with a different payload.
- Inserts the event and updates the score in one transaction.
- Keeps authorization and participant/player validation.

## Verification
- Source file fetched from GitHub and reviewed.
- Static source checks only.
- PostgreSQL compilation not run.
- Concurrency behaviour not proven.
- No Supabase project modified.
- No application code changed.
- No production deployment.

## Remaining gates
- Run duplicate and concurrent event tests in disposable PostgreSQL.
- Add automated substitution window identifiers. Current Batch 34 substitution window count is period-based and does not represent multiple windows within one half. Do not claim precise window enforcement until this is corrected.
- Confirm substitution limits and extra-time rules for RTL competition regulations.
- Continue RLS, privacy and mobile integration tests.
