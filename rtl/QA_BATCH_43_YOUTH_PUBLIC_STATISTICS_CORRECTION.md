# RTL Batch 43: Youth Public Statistics Completion-State Correction

## Confirmed issue
The current public.rtl_youth_player_statistics view counts appearance rows from fixtures with published_at set, regardless of fixture status. Its event aggregation also accepts any published fixture status. This allows provisional live or other non-final fixture data to contribute to public player statistics.

The current staging fixture inventory returned one published full_time fixture and one unpublished scheduled fixture. The data set does not currently demonstrate a published live fixture, so the issue is confirmed from the view definition, not from an observed incorrect public statistic.

## Draft correction
The replacement view restricts both appearance and event aggregations to fixtures where:
- status = full_time
- published_at is not null

The outer player/organisation/competition approval and consent predicates remain unchanged. The view keeps security_barrier=true. Existing grants are not intentionally changed by CREATE OR REPLACE VIEW.

## Scope
- One public view only.
- No base table changes.
- No new tables, functions or services.
- No changes to senior statistics, standings or other public views.
- No app source changes.

## Validation
Completed:
- Current view definition inspected from staging.
- Fixture status distribution inspected read-only.
- Corrected SQL draft created.
- SQL draft includes transaction rollback and post-change grant checks.

Pending:
- SQL has not been executed.
- PostgreSQL compilation not verified.
- View output not compared against seeded fixtures.
- Anon/authenticated role tests not run.
- Supabase linter not rerun.
- No deployment.

## Acceptance tests for disposable QA
1. A published full_time fixture contributes appearances, minutes, goals and assists.
2. A published live fixture contributes none of those statistics.
3. A published scheduled fixture contributes none.
4. An unpublished full_time fixture contributes none.
5. Pending, rejected, unapproved and non-consented players remain absent.
6. Existing approved, consented players remain visible with the same output columns.
7. Existing public SELECT grants remain intact.
8. No regression to public youth standings or match centre.

This is a targeted draft, not a completed production fix.
