# RTL Batch 78: Senior Authentication and Database Contract

Date: 2026-12-19
Target: existing staging project rmftoabjghnhqmueyvos (read-only inspection only)
QA branch: qa/rtl-tournament-simulation-2026-12-19

## Verified current database baseline
- Project status: ACTIVE_HEALTHY, PostgreSQL 17.12, region eu-west-1.
- Senior category exists: slug urr-third-division, competition_type senior, active.
- Two senior competitions reference the senior category: URR Third Division is unpublished; RTL TEST COMPETITION. is published.
- Existing senior base tables and views: rtl_senior_clubs, rtl_senior_players, rtl_senior_fixtures, rtl_senior_match_events, rtl_senior_player_match_appearances, rtl_public_senior_clubs, rtl_senior_player_statistics and rtl_senior_standings.
- Senior clubs already have organization_id and reference public.rtl_organizations.
- Existing senior tables have RLS enabled.
- rtl_senior_match_lineups and the newer match-state, team-sheet, substitution and shootout tables are absent. Youth rtl_app match tables are separate and are not assumed compatible.
- Existing senior fixtures use scheduled_at, assigned_official_user_id and status text. The old UI expects match_started_at and elapsed_seconds, which are absent from the inspected base table.

## Verified authorization baseline
- public.rtl_staff_role includes main_admin, rtl_staff, match_official, club_manager and league_organiser. It does not include urrfa_manager.
- public.rtl_is_competition_manager() returns true only for main_admin and rtl_staff.
- Existing senior table manager policies rely on rtl_is_competition_manager(), so senior write access is currently limited to those global roles.
- Active staff assignment counts: 1 main_admin global assignment, 16 club_manager assignments all linked to approved academy organisations, and 2 league_organiser assignments linked to approved league-organiser organisations.
- Two senior club rows are pending and linked to approved senior_club organisations. No active club_manager assignment is currently linked to a senior_club organisation.
- No dedicated URRFA manager role or assignment exists in the current role enum.

## Integration decision
Do not map a generic academy club_manager or league_organiser to URRFA-wide senior administration. That would grant the wrong scope.

The database needs an explicit governing organisation / ownership relationship for the URR Third Division, then a scoped assignment policy. The exact role design must preserve:
- Main Admin and RTL Staff global oversight.
- URRFA senior competition manager access limited to the URR Third Division competition and its records.
- Senior club manager access limited to their own club and players, not fixtures or other clubs.
- Assigned match official access limited to their assigned fixture and permitted match operations.
- Public access limited to published competition data and approved/public player information.

The current URR Third Division competition has owner_organization_id NULL. Do not infer or attach an organisation. A governing organisation must be explicitly selected and approved before adding scoped manager access.

## Old UI compatibility blockers
- Historical senior UI expects legacy REST helpers and sessionStorage tokens. The current app uses Supabase Auth and staff assignments.
- Historical senior UI expects rtl_senior_match_lineups, absent from the current database.
- Historical fixture clock fields do not match the existing senior fixture table.
- Historical public queries use season_year and top-scorer view names not established in the current table inventory.
- Historical lineup persistence is delete-then-insert and unsafe.

## Batch 78 result
- Database and role contract inspected: VERIFIED.
- Senior manager scope: BLOCKED pending governing organisation ownership decision.
- UI integration: NOT IMPLEMENTED.
- SQL/migration changes: NONE.
- Browser/runtime/role tests: NOT RUN.
- Production deployment: NOT APPROVED.

## Next implementation batch
1. Confirm and record the governing URRFA organisation against the existing senior competition. Do not infer its owner.
2. Add scoped senior manager authorization without broadening academy or league-organiser permissions.
3. Align senior fixture clock, lineup, substitution, event and shootout data contracts with actual tables and reviewed migration drafts.
4. Implement the senior UI on the current Supabase client and current auth session.
5. Add transactional lineup persistence and test role isolation before UI activation.
