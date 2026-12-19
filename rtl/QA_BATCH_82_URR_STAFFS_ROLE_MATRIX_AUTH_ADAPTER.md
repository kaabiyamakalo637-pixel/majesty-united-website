# RTL QA Batch 82: URR STAFFS Role Matrix and Auth Adapter

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19

## Completed
1. Re-inspected current RTL app authentication and workspace selection source.
2. Confirmed existing getStaffAccess() rejects users with no active rtl_staff_assignments row.
3. Confirmed activateStaffWorkspace() routes only the five existing roles.
4. Confirmed updateAdminAccess() treats only club_manager, league_organiser and match_official as restricted roles. A new URR STAFFS role must be added to this restricted list or it risks inheriting central admin panels.
5. Created an isolated-database authorization test matrix.
6. Created the current-auth adapter design, including migration-absent handling and separate competition scope.

## Critical integration finding
URR STAFFS-only accounts will not be able to sign in through the current app flow until getStaffAccess() is extended to discover dedicated senior-management assignments independently of rtl_staff_assignments. The UI must preserve group_id and competition_id and route the role to a dedicated dashboard. This change is intentionally not wired yet because the backend migration has not passed isolated PostgreSQL/RLS/JWT validation.

## Files committed
- rtl/qa/rtl_urr_staffs_authorization_test_matrix.sql
  Commit: a3626e5c721f6f2f0b96b787045c3296c12f1f35
- rtl/qa/RTL_BATCH_82_URR_STAFFS_AUTH_ADAPTER.md
  Commit: dfde074326aa394cd3e09bbe2b667a6c72100ff4

## Status
- Source inspection: complete.
- Role matrix: drafted, not executed.
- Auth adapter design: complete, not implemented.
- App source: unchanged.
- Supabase schema/data: unchanged.
- PostgreSQL migration execution: pending.
- JWT/RLS simulation: pending.
- Browser/mobile verification: pending.
- Production deployment: not approved and not performed.

## Next
Review and harden the migration constraints and RLS boundaries, then prepare a controlled integration patch only after database validation is available. Do not treat the static matrix as a passing test.
