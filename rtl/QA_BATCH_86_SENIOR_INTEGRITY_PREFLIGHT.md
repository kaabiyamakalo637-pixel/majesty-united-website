# RTL QA Batch 86: Senior Integrity Preflight and Legacy Compatibility

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19

## Completed

1. Re-read the full URR STAFFS migration draft and Batch 85 test scripts.
2. Inspected the historical senior UI's event recording and own-goal scoring semantics.
3. Queried the current senior event constraints and columns.
4. Ran the six read-only data-integrity preflight checks against rtl-staging.
5. Added a public-data and legacy event compatibility regression matrix.

## Live staging read-only preflight

All six checks returned zero violations:
- Fixture home/away clubs belong to fixture competition: 0.
- Event club belongs to fixture: 0.
- Event primary player belongs to event club: 0.
- Related event player belongs to a fixture participant: 0.
- Player appearance club/player match fixture: 0.
- Senior clubs attached only to senior league competitions: 0.

These are read-only observations on existing staging data. No trigger or policy migration was applied.

## Compatibility findings

Historical URRFA UI confirms:
- own_goal is credited to the opposing side in score calculation.
- player_id still identifies the player who committed the own goal.
- club_id is the selected player's team.
- penalty_goal is a scoring event.
- Player selection is optional for some events.
- Current event schema has non-null club_id and nullable player_id/related_player_id.

The Batch 84 trigger draft's primary-player check is consistent with these semantics. Related player validation remains restricted to the two fixture participants.

## Public data and security

Existing senior public views enforce:
- Published competition checks.
- Approved club checks.
- Approved player checks for senior statistics.
- public_profile_approved and guardian_consent_at for player statistics.
- No direct anonymous SELECT policy on rtl_senior_players.

The security advisor still flags SECURITY DEFINER views. Do not convert them blindly to security_invoker. That requires checking underlying grants and RLS behaviour for the public pages first.

## New QA file

- rtl/qa/rtl_senior_public_data_legacy_compatibility_matrix.sql
- Commit: ba207d44ce3ddd3a7150a3e6835a99fa454eb773

## Status

- Read-only staging integrity preflight: TESTED, all six checks zero.
- Historical own-goal/event semantics: REVIEWED.
- Public data filters: INSPECTED.
- New regression matrix: COMMITTED, not executed.
- Migration PostgreSQL parsing: NOT TESTED.
- Trigger runtime: NOT TESTED.
- JWT/RLS simulation: NOT TESTED.
- Current-auth senior UI integration: NOT IMPLEMENTED.
- Production deployment: NOT APPROVED.

## Next batch

Resolve the remaining migration security and compatibility blockers, then prepare the current-auth senior module adapter. Keep the existing staging database unchanged until the full migration passes isolated PostgreSQL and role/JWT tests.
