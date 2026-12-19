# RTL Batch 98: URR STAFFS Senior Workspace Shell

Date: 2026-12-19
Branch: `qa/rtl-tournament-simulation-2026-12-19`

## Implemented

Added a dedicated URR STAFFS Senior Competition Centre to `rtl/index.html`.

- Workspace appears only for the `urr_staffs_manager` role.
- Activation passes the assigned competition ID and name from Batch 97.
- The workspace checks the active competition scope before and after data retrieval.
- Club records are queried by the assigned competition ID.
- Fixture records are queried by the assigned competition ID.
- Player records are queried only for club IDs returned by the competition-scoped club query.
- Displays senior club register, player register and fixture list.
- Displays record totals and explicit empty states.
- Escapes displayed database values.
- Handles missing/unavailable senior schema or access policies with a clear read-only message.
- No insert, update, upsert or delete controls are exposed in this batch.

## Live schema facts used

Read-only staging catalog queries confirmed these base columns:
- Clubs: `id, competition_id, club_name, short_name, location, status`.
- Players: `id, club_id, full_name, date_of_birth, position, shirt_number, status`.
- Fixtures: `id, competition_id, round_label, home_club_id, away_club_id, scheduled_at, venue, status, home_score, away_score`.

No database writes or schema changes were performed.

## Source verification

Re-fetched the committed app source. All 11 source checks passed:
- dashboard markup and role visibility
- activation and competition scope guard
- competition-scoped club query
- competition-scoped fixture query
- player query constrained to scoped club IDs
- missing schema/access error state
- read-only query path with no mutation calls
- escaped displayed values
- restricted-role visibility

Source SHA: `dab9b1b80f500384d8a5d1f71f84568640d9283c`
Bytes: 663,565
Lines: 8,120

## Status

- Workspace shell and read-only data views: IMPLEMENTED.
- Static source checks: PASSED.
- Live browser rendering: NOT TESTED.
- Authentication/JWT and RLS runtime: NOT TESTED.
- Club registration and player approval workflows: PENDING.
- Fixture creation/editing and official assignment: PENDING.
- Live match operation controls: PENDING.
- Database migrations: NOT EXECUTED.
- Staging and production: UNCHANGED.

## Next batch

Add controlled senior club and player registration/review workflows only after the isolated PostgreSQL 17 migration chain and RLS tests pass. Do not enable write controls against the current staging schema.
