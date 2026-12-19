# RTL Batch 46: Knockout Finalization and Shootout Results

Status: Database design draft committed and statically checked. No schema changes executed.

## Confirmed live staging gap
The current `rtl_fixtures` table stores regulation/extra-time aggregate scores and match period, but has no dedicated shootout score or shootout winner columns. The existing `rtl_finalize_competition(uuid)` function selected semi-finals, final and third-place match by exact round labels and derived winners from home_score/away_score only. It therefore rejected a level score decided by penalties.

## Batch 46 draft changes
`rtl/qa/migrations/20261219_knockout_shootout_result_foundation_draft.sql` now proposes:
- dedicated home and away shootout scores;
- explicit shootout winner team ID;
- checks for nonnegative scores, decisive shootout tally, correct winner and full-time match status;
- replacement `rtl_finalize_competition(uuid)` that uses the explicit shootout winner when the match score is level;
- validation that there is exactly one active fixture for each semi-final and final label;
- validation that final participants match the semi-final winners;
- validation that third-place participants match the semi-final losers;
- optional third-place fixture, preserving the current function's behaviour;
- result record upsert with champion, runner-up, third and fourth place.

The migration remains wrapped in BEGIN/ROLLBACK. It has not been executed. No database schema or data has changed.

## Static verification
- Draft contains all three shootout columns.
- Shootout validation rejects a non-full-time or non-level match, tied shootout tally, and a winner inconsistent with the tally.
- Finalization derives semi-final and final winners from the shootout winner only when the match score is level.
- Third-place winner uses the same decision rule.
- Active round fixture cardinality checks are present.
- Draft ends in ROLLBACK.

These checks are source-level only. PostgreSQL compilation, trigger execution, function execution, and role-permission tests remain pending.

## Remaining decisions and blockers
1. Round labels remain exact text labels: `semi-final 1`, `semi-final 2`, `final`, `third-place match`. A controlled round identity should replace free text before automatic bracket generation.
2. Automatic group-to-knockout qualification is not implemented. It must consume configured qualification rules and group-aware standings, not hardcode a number of qualifiers.
3. Competition result score fields currently hold the match score for each placing team. Public UI still needs to show the shootout tally separately from the match score.
4. The finalizer still requires Main Admin authorization. Role scope and execute grants require isolated role-based tests.
5. The fixture winner validation trigger draft and finalizer draft need PostgreSQL execution in an isolated database before any migration is approved.

## QA status
- Live staging schema/function inspected read-only.
- SQL draft committed and fetched back from GitHub.
- No database migration executed.
- No finalization RPC executed.
- No browser integration test.
- No production deployment.
