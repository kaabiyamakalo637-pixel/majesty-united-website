# RTL Batch 69: Senior Scope and EXECUTE Privilege Hardening Draft

Date: 19 December 2026
Branch: qa/rtl-tournament-simulation-2026-12-19
Status: SQL draft committed and source-verified. Database execution and runtime tests remain blocked.

## Work completed

Added:
- rtl/qa/migrations/20261219_senior_scope_and_execute_hardening_draft.sql

Commit: 624bbab0e5c45cde05be2ccc28a7ab4b89e321ef

This is a new additive draft. It does not replace the existing application source or modify any Supabase project.

## Corrections in this draft

1. Team-sheet parent scope
   - Adds a trigger guard requiring the selected club to be the home or away participant in the referenced fixture.

2. Substitution scope
   - Adds a trigger guard requiring the fixture, club and both players to match.
   - Requires both players to appear on that club's approved team sheet.

3. Shootout scope
   - Adds a trigger guard requiring the fixture, kicking club and player to match.
   - Requires the kicker to appear on the approved team sheet.

4. Function execution privileges
   - Revokes default PUBLIC and anon execution from the senior authorisation helpers.
   - Retains authenticated execution for RLS helper calls.
   - Revokes PUBLIC and anon execution from the senior match RPCs, then grants authenticated execution.
   - Revokes direct client execution from trigger-only integrity guards.

## Static checks

Completed:
- Confirmed the RPC signatures against the committed Batch 33, Batch 34 and Batch 37 draft definitions.
- Confirmed the new file was committed on the intended isolated QA branch.
- Confirmed the patch is separate from the live application file.

Not completed:
- PostgreSQL parsing/compilation.
- Trigger creation and execution tests.
- Function ACL inspection after migration.
- JWT/RLS role matrix.
- Concurrency and idempotency tests.
- Supabase security linter.
- Browser or mobile integration.

## Important implementation boundary

The trigger guards add defence in depth. They do not replace the transactional RPC checks. The full migration chain must be applied in order to a disposable QA database before any runtime claim is made.

The shootout reduction-to-equate policy and approved kicker ordering remain open competition-rule decisions. Batch 69 does not silently decide either matter.

## Current release status

- Batch 68 baseline reconciliation: completed.
- Batch 69 source-level hardening draft: completed.
- Existing Supabase projects: unchanged.
- Isolated QA database: not available.
- Migration execution: blocked.
- Senior module runtime QA: not passed.
- Production deployment: not performed.

## Next step

Secure an isolated disposable PostgreSQL/Supabase QA target without creating a paid service or changing the existing RTL projects. Then run the ordered migration chain, fix compilation errors, and execute the full role and tournament integrity test suite.
