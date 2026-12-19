# RTL Batch 30: Senior Match Integration Compatibility Audit

Status: static compatibility audit completed. No senior source integration implemented.
QA branch: qa/rtl-tournament-simulation-2026-12-19
Candidate app baseline: release/rtl-stable-2026-12-16
Reference senior implementation: rtl-match-restore
Database inspected read-only: rmftoabjghnhqmueyvos

## 1. Executive result

The restored senior match module cannot be copied directly into the modern release app. It targets a different senior database shape and an older authentication model.

The modern staging database has senior clubs, players, fixtures, match events and player appearances. It does not have the legacy senior match-lineup table or match clock columns required by the restored live match module.

The modern senior fixture status constraint also rejects several match phases used by the restored module. Senior live match integration remains blocked until a compatibility migration and modern-auth adapter are designed, reviewed and tested in an isolated database.

## 2. Source compatibility

The release candidate source does not contain the legacy senior live module functions and markup. The reference branch includes:
- Senior fixture selection and live match summary.
- Live match clock and configurable extra-time period length.
- First-half kickoff, pause, resume, half-time and second-half kickoff.
- End normal time, extra-time first period, extra-time half-time, second period and end extra time.
- Penalty shootout and match completion controls.
- Goal, penalty goal, own goal, yellow card, red card, second yellow, substitution and missed penalty events.
- Senior line-up loading and rendering.

The reference implementation uses legacy helpers such as rtlRequireManager(), rtlSeniorQuery(), rtlSeniorPost() and rtlSeniorPatch(). The modern release uses Supabase Auth and rtl_staff_assignments. The old auth helper must not be copied into the release branch.

## 3. Modern senior database shape

Confirmed modern tables and important columns:

### rtl_senior_fixtures
- id, competition_id, round_label
- home_club_id, away_club_id
- scheduled_at, venue, status
- home_score, away_score
- assigned_official_user_id
- match_report, created_by, timestamps

Missing from modern table:
- match_started_at
- elapsed_seconds
- explicit match_period
- extra-time period configuration
- shootout state and winner fields

### rtl_senior_match_events
- fixture_id, club_id, player_id, related_player_id
- event_type, minute, added_time_minute
- notes, recorded_by, created_at

Missing:
- client_event_id or equivalent idempotency key.
- Explicit shootout kick records and sequence state.

### rtl_senior_player_match_appearances
- fixture_id, club_id, player_id
- started, minutes_played
- Unique fixture/player constraint.

This is not equivalent to the legacy rtl_senior_match_lineups table. It records appearance and started status, but the inspected columns do not include shirt number, captain, goalkeeper, display order, formation or substitution state.

### Other tables
- rtl_senior_clubs includes competition_id, approval status, organisation link and crest_url.
- rtl_senior_players includes club_id, player identity, DOB, shirt number, photo, approval status and public profile consent fields.
- rtl_staff and rtl_staff_assignments provide modern staff role and organisation assignment context.

## 4. Database constraints and validation

Confirmed senior fixture status CHECK currently permits:
- draft
- scheduled
- live
- half_time
- completed
- postponed
- cancelled

The restored match module writes additional phases:
- paused
- normal_time_end
- extra_time_first_half
- extra_time_half_time
- extra_time_second_half
- extra_time_end
- penalties

Those values fail the modern status constraint if written to status. The modern design should separate lifecycle status from match_period rather than expanding one status field to mix both concepts.

Current constraints:
- Home and away clubs must differ.
- Scores must be nonnegative and both scores must be null or both non-null.
- Senior fixture must belong to the URR Third Division category and both clubs must belong to that competition.
- Assigned official must be active Match Official.
- Appearance club must be a fixture participant.
- Appearance player must belong to the appearance club.
- Event club must be a fixture participant.
- Event player and related player must belong to the event club.
- Related player is allowed only for goal, penalty_goal and substitution event types.
- Appearance is unique per fixture/player.
- Event minute is bounded 0-150 and added time 0-30.

These checks are useful but do not prove a complete lineup, substitution, shootout or phase-transition workflow.

## 5. Authentication and authorisation adapter

Modern release roles include Main Admin, RTL Staff, Match Official, Club Manager and League Organiser, backed by Supabase Auth and staff assignments.

The modern assigned-official helper checks that:
- the user is active Match Official staff;
- the fixture's assigned_official_user_id matches auth.uid().

The senior official update guard prevents an assigned official from changing fixture identity, competition, teams, scheduling, round, venue, assigned official and creator fields. It permits match status, score and report updates.

The modern integration must use these helpers and RLS policies. Do not rely on sessionStorage role values or legacy manager-only auth.

## 6. Required compatibility design

Keep senior history tables intact. Add a modern adapter and reviewed schema extension rather than replacing or renaming existing records.

Recommended logical model:
1. Keep status for fixture lifecycle: draft, scheduled, live, half_time, completed, postponed, cancelled.
2. Add match_period for first_half, paused, half_time, second_half, normal_time_end, extra_time_first_half, extra_time_half_time, extra_time_second_half, extra_time_end, penalty_shootout and full_time.
3. Add clock_elapsed_seconds and clock_started_at with nonnegative and valid phase rules.
4. Store extra-time period length on fixture or a competition rule, with a defined default and upper bound.
5. Extend appearance/lineup data for shirt number, captain, goalkeeper and display order, while preserving the unique fixture/player constraint.
6. Add a substitution record with outgoing and incoming player, club, event time, and idempotency key. Validate both players belong to the club and prevent duplicate or impossible substitutions.
7. Add shootout kick records with sequence number, club, kicker, result and idempotency key. Enforce one kick per eligible player per round and define eligibility for substituted players.
8. Add a client_event_id or equivalent unique idempotency key for event writes.
9. Define public visibility and publication rules for senior lineups and live match data. Do not assume youth publication rules apply automatically to senior data.
10. Keep score updates and event writes transactional so retries do not double-count goals.

All additions require a migration review and backup/rollback plan before application.

## 7. Mandatory test matrix

A. Authentication:
- Main Admin and RTL Staff have intended global senior controls.
- Assigned Match Official can update only assigned match fields.
- Unassigned official cannot update fixture or record events.
- Club Manager and League Organiser access stays within authorised organisation/competition boundaries.
- Anonymous users see only published public data.

B. Fixture and clock:
- Valid first-half kickoff, pause, resume and half-time transitions.
- Second-half kickoff and normal-time completion.
- Extra-time start, half-time, second period and completion.
- Penalty phase and final completion.
- Clock resumes from persisted elapsed seconds after reload.
- Clock never runs after full-time.
- Invalid phase transitions are rejected by the database.

C. Lineups and substitutions:
- Exactly 11 starters per team where full match sheets are required.
- No duplicate player or shirt number.
- Player belongs to selected club.
- Incoming player is on the submitted bench and outgoing player is active.
- A player cannot be substituted twice or return after substitution unless the competition rule explicitly permits it.
- Substituted player is removed from active lineup and is ineligible for shootout under the current RTL requirement.

D. Events and scoring:
- Goal, penalty goal and own goal update the correct team score.
- Cards and substitutions do not alter score.
- Duplicate client event retry does not duplicate the event or score.
- Event minute and added time are valid.
- Player and related player belong to the event club.

E. Shootout:
- Kicks alternate between teams.
- Each eligible player takes one kick before a second round.
- Substituted players cannot take a kick.
- Missed and scored kicks persist.
- Winner is calculated only when mathematically decided or after required equal kicks.
- Shootout winner is stored separately from regulation score.

F. Public and mobile:
- Published live fixture appears on public match centre.
- Events refresh without manual page reload.
- Lineups respect team/publication visibility.
- Crest, score, period and clock remain readable on mobile.
- No pitch view is introduced. Use the requested compact team lineups.

## 8. Batch 30 outcome

Completed:
- Compared senior reference source with modern release source.
- Inspected modern senior table columns and constraints.
- Inspected senior fixture, event, appearance and official validation functions.
- Confirmed legacy match phase values conflict with the modern fixture status CHECK.
- Defined modern authentication adapter requirements.
- Defined compatibility model and test matrix.

Pending:
- Modern senior UI adapter implementation.
- Reviewed schema extension and rollback migration.
- Isolated database branch or disposable QA database.
- Senior match lifecycle and clock runtime tests.
- Lineup, substitution, shootout and public visibility tests.
- Mobile regression tests.

Not performed:
- No database writes or migrations.
- No source code changes.
- No senior history imports or transformations.
- No deployment.

Launch status: senior live match operations are NOT certified. The restored senior match module must not be merged directly into the modern release.
