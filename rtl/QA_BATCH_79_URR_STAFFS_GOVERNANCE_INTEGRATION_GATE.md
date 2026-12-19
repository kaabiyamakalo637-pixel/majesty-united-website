# RTL QA Batch 79: URR STAFFS Governance and Senior Module Integration Gate

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19
Status: READ-ONLY AUDIT COMPLETE. IMPLEMENTATION NOT STARTED.

## Decision captured
The project owner designated "URR STAFFS" as the governing management group for the URR Third Division. This is a management-group label, not yet a verified database organisation record or a verified staff assignment.

## Verified current database facts
Project: rmftoabjghnhqmueyvos (rtl-staging), inspected read-only.

Approved organisations:
- Majesty United Football Academy, type academy, RTL-ORG-0001.
- Bena Basse FA, type senior_club, RTL-ORG-0002.
- Bakadaji FC, type senior_club, RTL-ORG-0003.
- Basse Football League Organising Committee, type league_organiser, RTL-ORG-0004.

No organisation named URR STAFFS exists in the inspected organisation list. The active URR Third Division competition has owner_organization_id NULL. Do not silently attach it to Basse Football League Organising Committee or either senior club.

Existing roles in rtl_staff_role: main_admin, rtl_staff, match_official, club_manager, league_organiser. There is no urrfa_manager role.

Current app authorization:
- Main Admin and RTL Staff receive central admin workspace access.
- Match Official, Club Manager and League Organiser are restricted to their respective workspaces.
- No URR STAFFS-specific assignment or scope exists in the current app.

Existing senior RLS:
- Senior club, fixture, player, match-event and appearance management policies use rtl_is_competition_manager(), which currently grants global Main Admin / RTL Staff scope.
- Assigned officials have narrower fixture-bound access.
- Public fixtures require a published competition.
- Public match events require a published competition and live, half_time or completed fixture.
- Senior players have no general public SELECT policy in the inspected policy set. Public player information must not be exposed through a new direct query without an explicit privacy-safe contract.

## Existing senior schema compatibility
Existing tables and usable fields:
- rtl_senior_clubs: competition_id, club_name, short_name, location, home_ground, contact details, crest_url, status, review fields, organization_id.
- rtl_senior_players: club_id, full_name, date_of_birth, nationality, position, shirt_number, registration_number, photo_url, guardian_consent_at, public_profile_approved, status, approval fields.
- rtl_senior_fixtures: competition_id, round_label, home_club_id, away_club_id, scheduled_at, venue, status, scores, assigned_official_user_id, match_report.
- rtl_senior_match_events: fixture_id, club_id, player_id, related_player_id, event_type, minute, added_time_minute, notes, recorded_by.
- rtl_senior_player_match_appearances: fixture_id, club_id, player_id, started, minutes_played.

Important existing constraints:
- Senior club name unique per competition.
- Senior fixture home and away clubs must differ.
- Fixture scores must both be null or both be set and non-negative.
- Fixture statuses are draft, scheduled, live, half_time, completed, postponed, cancelled.
- Senior player positions are Goalkeeper, Defender, Midfielder, Forward.
- Shirt numbers are 1-99.
- Match events are constrained to goal, own_goal, penalty_goal, yellow_card, red_card, second_yellow, substitution, penalty_missed.
- Appearance player is unique per fixture.

Missing tables previously verified:
- rtl_senior_match_states
- rtl_senior_team_sheets
- rtl_senior_team_sheet_players
- rtl_senior_match_substitutions
- rtl_senior_match_shootout_kicks
- rtl_senior_match_lineups

## Integration risks confirmed
- Historical senior UI was removed from the current QA app source.
- Historical UI uses legacy REST/session token helpers and old role names, incompatible with current Supabase Auth and rtl_staff_assignments.
- Historical UI expects legacy senior columns including season_year and a rtl_senior_match_lineups table, neither verified in the current schema.
- Historical lineup save uses delete-then-insert, which is non-atomic and must not be restored.
- Existing senior schema has no match clock state, safe team-sheet persistence, substitution transaction or shootout-kick storage.

## Approved implementation direction
1. Keep one combined RTL platform and release. Do not split the senior module absent a proven technical blocker.
2. Use the existing Supabase Auth client and current staff assignment model. Do not restore legacy auth/session code.
3. Keep Main Admin and RTL Staff as global oversight roles.
4. Add a dedicated URR STAFFS management scope for the URR Third Division only after a durable governing organisation and assignment mapping are represented and validated.
5. Do not grant access to the Basse Football League Organising Committee or any senior club by assumption.
6. Senior club managers, if enabled later, must be scoped to their own club and players only.
7. Assigned match officials remain scoped to their assigned fixtures.
8. Public senior pages must use published competition data and privacy-approved player data only.
9. Rebuild match lineups, clock, substitutions and shootout only after the database contracts are reviewed and tested. Do not use the historical delete-then-insert lineup flow.
10. No changes to staging or production database. No deployment. No paid Supabase branch.

## Batch 79 test status
- Read-only organisation inventory: PASS.
- Read-only role and RLS policy inspection: PASS.
- Senior schema and constraint inventory: PASS.
- Historical/current app compatibility recheck: PASS.
- Browser, mobile, authenticated role simulation: NOT RUN.
- SQL migrations: NOT applied.
- Production deployment: NOT approved.

## Next batch
Prepare a review-only, scoped URR STAFFS authorization migration draft and an integration adapter for current Supabase Auth. First prove the competition-to-governing-organisation relationship and role assignment model. Keep all writes out of live staging until the migration and role matrix have been reviewed and an isolated test environment exists.
