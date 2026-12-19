# RTL Batch 95: Live Staging Schema Contract Audit

Date: 2026-12-19
Target inspected: `rtl-staging` (`rmftoabjghnhqmueyvos`)
Method: read-only PostgreSQL catalog and row-count queries only.

## Environment

- Supabase project status: ACTIVE_HEALTHY.
- PostgreSQL: 17.12.
- Schemas inspected: public, rtl_app, rtl_private.
- No SQL writes, migrations, data changes or policy changes were made.

## Existing senior baseline confirmed

The following legacy senior objects exist in public:
- `rtl_senior_clubs`
- `rtl_senior_fixtures`
- `rtl_senior_players`
- `rtl_senior_match_events`
- `rtl_senior_player_match_appearances`
- `rtl_senior_player_statistics` view
- `rtl_senior_standings` view

The base columns referenced by the senior match draft chain were checked against the live catalog. Key fixture, club, player, event and appearance identifiers and relationships exist. The required role helper functions also exist:
- `rtl_is_competition_manager()`
- `rtl_is_league_organiser_for_organization(uuid)`
- `rtl_is_club_manager_for(uuid)`
- `rtl_is_assigned_senior_official(uuid)`

Existing senior data counts at inspection:
- Senior clubs: 2
- Senior players: 0
- Senior fixtures: 0
- Senior match events: 0
- Senior player appearances: 0
- Senior competitions: 2

These are observed row counts, not a migration test.

## Missing objects required by the draft chain

The following match-operation tables do not exist in staging:
1. `rtl_senior_match_states`
2. `rtl_senior_team_sheets`
3. `rtl_senior_team_sheet_players`
4. `rtl_senior_match_substitutions`
5. `rtl_senior_match_shootout_kicks`

The `rtl_private` schema also does not currently exist. The reviewed correction and URR STAFFS drafts create it before their private trigger/helper functions.

The following URR STAFFS objects do not exist:
- `rtl_senior_management_groups`
- `rtl_senior_management_assignments`

This matches the expected draft scope. Their absence is not a live database defect until the approved implementation is scheduled.

## Compatibility notes

- Senior category metadata exists and supports the `senior` competition type used by the URR STAFFS guard.
- Competition kind supports `league`.
- Existing staff helper functions are present with the expected argument signatures.
- Existing senior tables use RLS.
- The live catalog does not prove the draft RLS policies, triggers, grants or RPC behaviour will work after installation.
- No URR STAFFS group or user assignment was seeded. The group must not be attached to an organisation or user without an explicit governance decision.

## Gate result

- Live baseline inventory: VERIFIED READ-ONLY.
- Existing senior objects: VERIFIED.
- Missing match-operation objects: VERIFIED.
- Draft dependency names and core column contract: PARTIALLY VERIFIED.
- Full SQL parser validation: NOT TESTED.
- Migration execution: NOT TESTED.
- RLS/JWT and concurrency: NOT TESTED.
- Staging and production: UNCHANGED.

## Next batch

The next step is to prepare a reproducible PostgreSQL 17 baseline from an authorised schema export, without copying production secrets or data. The current staging project does not have the five match-operation tables and is not to be used as a migration test target.
