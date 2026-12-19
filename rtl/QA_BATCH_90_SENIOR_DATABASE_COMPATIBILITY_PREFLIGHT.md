# RTL Batch 90: Senior Database Compatibility and Scope Preflight

Date: 2026-12-19
Project: `rtl-staging` (`rmftoabjghnhqmueyvos`)
Branch: `qa/rtl-tournament-simulation-2026-12-19`
Database checks were read-only. No DDL or DML was executed.

## Environment

- Project status: ACTIVE_HEALTHY.
- PostgreSQL: 17.12.
- Region: eu-west-1.
- Existing senior competition: URR Third Division.
- Competition ID: `afa57f1a-c536-4d0b-8346-81ab35ba94d4`.
- Competition kind/type: league / senior.
- Published: false.
- owner_organization_id: NULL.

## Current senior database inventory

Present:
- `rtl_senior_clubs`
- `rtl_senior_players`
- `rtl_senior_fixtures`
- `rtl_senior_match_events`
- `rtl_senior_player_match_appearances`
- Existing public senior views and legacy RLS policies.

Absent:
- `rtl_senior_management_groups`
- `rtl_senior_management_assignments`
- `rtl_senior_match_states`
- `rtl_senior_team_sheets`
- `rtl_senior_team_sheet_players`
- `rtl_senior_match_substitutions`
- `rtl_senior_match_shootout_kicks`

Current senior data counts:
- Senior clubs: 2.
- Senior players: 0.
- Senior fixtures: 0.
- Senior events: 0.
- Senior appearances: 0.

## Read-only integrity results

All returned zero violations:
- Fixture home and away clubs belong to fixture competition.
- Event club belongs to fixture.
- Event player belongs to event club.
- Appearance player belongs to appearance club.

These results confirm the current data has no rows violating these checks. They do not prove the draft triggers work.

## Existing authorization findings

- Existing senior table policies are PERMISSIVE.
- Existing manager policies use `public.rtl_is_competition_manager()`.
- Existing official access remains fixture-bound through assigned-official checks.
- Existing senior management group/assignment tables do not exist.
- Existing senior operation tables do not exist.
- No URR STAFFS assignment or active group exists.
- Existing SECURITY DEFINER functions in public have authenticated EXECUTE and anon EXECUTE revoked, consistent with current role design. Existing functions were not modified.

## Compatibility conclusion

The existing senior database foundation is present but currently empty apart from two senior club records. The URR STAFFS authorization draft and senior match-operations foundation are not installed. The senior UI adapter therefore cannot be end-to-end connected yet.

The current URR Third Division has no governing organisation attached. The URR STAFFS group model remains separate and must be explicitly created and assigned by Main Admin after migration validation. No organisation or owner link was inferred or changed.

## QA classification

- Project health and PostgreSQL version: VERIFIED.
- Senior table inventory: VERIFIED.
- Existing policy inventory: VERIFIED.
- Read-only integrity checks: TESTED, all zero violations.
- Migration parser: NOT TESTED.
- Trigger execution: NOT TESTED.
- JWT/RLS isolation: NOT TESTED.
- Senior workspace app integration: NOT IMPLEMENTED.
- Staging changes: NONE.
- Production deployment: NOT APPROVED.

## Next coordinated batch

1. Validate the complete senior migration set against a disposable PostgreSQL 17 database, including the existing senior schema baseline.
2. Fix any migration parse, dependency, ownership, grant or trigger issues found.
3. Run JWT/RLS role matrix and relational integrity tests.
4. Only after successful database tests, implement the senior authentication adapter and workspace UI as one app change.
5. Keep staging and production untouched until explicit authorization.
