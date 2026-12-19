# RTL Batch 91: Senior Match Security and Release-Gate Review

Date: 2026-12-19
Branch: `qa/rtl-tournament-simulation-2026-12-19`

## Scope

Reviewed the existing senior match foundation, RPC draft, integrity-correction draft, URR STAFFS authorization migration, and senior QA harnesses. Compared the draft contracts with the current read-only staging inventory from Batch 90.

No SQL was executed against Supabase. No staging or production database was changed.

## Changes committed

Updated `rtl/qa/migrations/20261219_senior_match_foundation_draft.sql`.

Commit: `6a57962d33cb57d0a1e57066053c44ace9e8f972`

1. Changed the three SECURITY DEFINER authorization helper functions to use an empty search_path. Their referenced relations and helper functions are schema-qualified.
2. Explicitly revoked EXECUTE from PUBLIC and anon for all three helpers.
3. Explicitly granted EXECUTE to authenticated, which is required by the RLS policies and RPCs.
4. Tightened public team-sheet player visibility. A player now also requires `public_profile_approved = true` and non-null `guardian_consent_at`.

These are draft-source corrections only. They are not deployed.

## High-priority issues still open

### 1. PostgreSQL parser/runtime validation
No local PostgreSQL server, Docker engine or SQL parser was available in this environment. Delimiter/static inspection is not equivalent to PostgreSQL parsing. The complete migration chain remains unvalidated.

### 2. Team-sheet cross-team race
The RPC draft checks for the same player in the opposing sheet, but the review path locks only the current team-sheet row. Two opposing approvals could race. A fixture-level lock or another database-enforced invariant is required before release.

### 3. Shootout sequencing
The existing draft itself records that its round calculation does not correctly model both teams' eligible kicker counts and sudden-death rules. It is not tournament-ready. The QA harness's synthetic alternation checks do not prove the RPC's live behavior.

### 4. Pause/resume and match clock
The original transition RPC deliberately blocks resume until the paused-period extension is installed. The later correction draft adds the paused period field, but the combined chain and transition behavior have not been run.

### 5. Match event and score idempotency
The event RPC locks the fixture and checks the client event key, which is a useful serialization boundary. Duplicate and concurrent requests still require actual database tests, including retry behavior and score invariance.

### 6. Public player privacy
The team-sheet player policy now checks profile approval and guardian consent. Public substitution and shootout player visibility still require a consistent privacy review and tests against the legacy public-player rules.

### 7. Senior match runtime harness
The existing harness contains expected-case checks and synthetic temporary-table simulations. It does not execute the complete RPC workflows, concurrency cases, role isolation or public Data API behavior. Some expected signatures and index names must be reconciled against the final migration set before it is treated as a release gate.

## Current compatibility position

The current staging database still lacks the new senior match-operation tables and URR STAFFS management tables. The draft migrations remain uninstalled. The URR Third Division competition remains unpublished and has no owner organisation attached.

The existing legacy senior tables and two club records remain untouched.

## QA status

- Read-only staging schema and data preflight: TESTED, Batch 90.
- Draft source security corrections: COMMITTED to QA branch.
- Static source review: COMPLETED for this batch.
- PostgreSQL syntax validation: BLOCKED, parser/runtime unavailable.
- Full migration-chain execution: NOT TESTED.
- Trigger runtime and RLS/JWT tests: NOT TESTED.
- Concurrency tests: NOT TESTED.
- Browser/mobile senior integration: NOT IMPLEMENTED.
- Staging changes: NONE.
- Production deployment: NOT APPROVED.

## Next coordinated batch

1. Resolve the open SQL design issues, especially team-sheet approval serialization, shootout order and privacy policy consistency.
2. Reconcile the harness against the final RPC signatures and constraints.
3. Establish a disposable PostgreSQL 17 test environment without creating a paid Supabase branch.
4. Run the full migration chain and runtime tests there.
5. Only then implement the URR STAFFS adapter and senior workspace in the app.
