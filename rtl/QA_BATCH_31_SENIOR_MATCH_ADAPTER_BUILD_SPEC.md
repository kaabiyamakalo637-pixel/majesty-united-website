# RTL Batch 31: Modern Senior Match Adapter Build Specification

Status: implementation contract prepared. No app or database changes.
Baseline: release/rtl-stable-2026-12-16
QA branch: qa/rtl-tournament-simulation-2026-12-19
Depends on: Batch 22 senior integration specification and Batch 30 compatibility audit.

## 1. Architecture decision

Use a release-native senior match adapter. Do not transplant the legacy senior module or its REST/auth helpers.

The adapter reads and writes the modern public schema through the existing Supabase client and active staff assignment. All authority remains in RLS and database functions. UI role checks only control presentation.

Keep existing senior clubs, players, fixtures, events and appearance records. Do not rewrite senior history.

## 2. Separate match state from fixture lifecycle

Keep rtl_senior_fixtures.status for fixture lifecycle only:
draft, scheduled, live, half_time, completed, postponed, cancelled.

Introduce a dedicated match-state record keyed by fixture_id. Required logical fields:
- fixture_id, primary key and FK to rtl_senior_fixtures.
- period_code: first_half, paused, half_time, second_half, normal_time_end, extra_time_first_half, extra_time_half_time, extra_time_second_half, extra_time_end, penalties, completed.
- elapsed_seconds: nonnegative integer, accumulated match time.
- clock_started_at: timestamptz, null while stopped.
- period_length_minutes: validated integer, default 45 for normal halves.
- extra_time_period_minutes: validated integer, default 15.
- state_version: monotonically increasing integer for optimistic concurrency.
- updated_by and updated_at for audit.

State transition writes must use a transaction/RPC and lock the match-state row. Reject invalid transitions and stale state_version updates. A running clock is calculated from elapsed_seconds plus server timestamp delta. Never persist a browser interval as authoritative time.

Transition rules:
- scheduled -> first_half on kickoff.
- first_half -> paused, half_time or normal_time_end.
- paused -> first_half or second_half or extra-time phase according to stored prior phase.
- half_time -> second_half.
- second_half -> paused or normal_time_end.
- normal_time_end -> extra_time_first_half or penalties or completed.
- extra_time_first_half -> extra_time_half_time.
- extra_time_half_time -> extra_time_second_half.
- extra_time_second_half -> extra_time_end.
- extra_time_end -> penalties or completed.
- penalties -> completed.
- completed is terminal. Reset is Main Admin-only and must create an audit entry.

The server must enforce phase boundaries. A UI clock reaching a display limit does not itself complete a period.

## 3. Dedicated team-sheet model

Decision: use a dedicated parent/child team-sheet model rather than overloading rtl_senior_player_match_appearances.

Parent team sheet:
- id, fixture_id, club_id.
- submitted_by, submitted_at.
- review_status: draft, submitted, approved, rejected, rectification_requested.
- is_public, reviewed_by, reviewed_at, review_note.
- Unique fixture_id + club_id.

Player selection child:
- team_sheet_id, player_id.
- is_starting, shirt_number, is_captain, is_goalkeeper, display_order.
- Unique team_sheet_id + player_id.
- Unique team_sheet_id + shirt_number.
- Captain and goalkeeper constraints must be enforced at approval, because they depend on the complete sheet.

Approval transaction must verify:
- Club is one of fixture participants.
- Exactly 11 starters.
- No duplicate player across either club's approved sheet.
- Shirt numbers unique within the submitted club sheet.
- Captain and goalkeeper are starters.
- All selected players are approved and belong to that club.
- Fixture/competition is in a state accepting team sheets.

A submitted or approved sheet must not be silently overwritten. Changes after submission return it to pending review and retain review history. Public access requires approved competition, public fixture and approved team sheet with is_public=true.

On match start, create or reconcile rtl_senior_player_match_appearances from the approved starting XI and bench selections. Preserve one appearance per player per fixture. Record later substitutions against this canonical matchday selection.

## 4. Substitution model

Create a dedicated substitution record:
- id, fixture_id, club_id.
- player_off_id, player_on_id.
- match_elapsed_seconds, period_code, minute, added_time_minute.
- recorded_by, client_event_id, created_at.

Transactional validation:
- Fixture is in an active match phase.
- Official is assigned, or caller is authorised Main Admin/RTL Staff.
- Both players belong to the club.
- Player off is currently active.
- Player on is on the approved bench and has not entered.
- Neither operation has already been applied.
- Enforce competition substitution limits once competition rules are configured. Until then, do not invent a numeric limit.
- Reject same player off/on.
- Update appearance minutes and active state consistently.
- Keep event and substitution row atomic.

Current RTL requirement: a substituted-off player is ineligible for penalty shootout. If future competition rules allow re-entry, make it an explicit competition setting rather than silently changing this rule.

## 5. Event integrity and idempotency

Add client_event_id UUID to senior events, unique per fixture. Every client write generates one UUID and reuses it for retries.

Preferred write path: transactional RPC:
1. Check caller role and assigned fixture.
2. Lock fixture and match-state rows.
3. Insert event with client_event_id.
4. If duplicate key, return the existing event without applying score again.
5. Validate event club and player ownership.
6. Update score exactly once for goal, penalty_goal or own_goal.
7. Commit event and score together.

Own goal credits the opposing club. Penalty goal in ordinary match play updates regulation score. Shootout kicks do not update home_score or away_score.

Keep minute and added_time_minute distinct. Store elapsed seconds as canonical event time and derive display minute, so extra-time and pause/resume remain consistent.

## 6. Penalty shootout model

Create a dedicated shootout-kick table:
- id, fixture_id, sequence_number.
- club_id, player_id.
- result: scored, missed, saved, woodwork.
- taken_at_elapsed_seconds, recorded_by.
- client_event_id.
- Unique fixture_id + sequence_number.
- Unique fixture_id + player_id + round_number, with round_number explicit.

Rules:
- Only start shootout after normal time or extra time has ended.
- Teams alternate kicks.
- First-round order is stored and stable.
- A player takes one kick before any player takes a second kick.
- Substituted-off players are excluded.
- Only eligible players in the approved matchday squad participate.
- Early termination uses remaining kick counts and mathematical clinch logic.
- If tied after equal first-round kicks, enter subsequent rounds. Each eligible player takes one kick per round before any repeat.
- Persist winner separately from regulation score.
- Prevent duplicate kick submissions through client_event_id and sequence uniqueness.

A database transaction determines the next kicking team and whether the shootout is decided. Do not let the browser calculate final authority.

## 7. Authentication and permissions

Use the release app's Supabase Auth session and active rtl_staff_assignments. Respect multiple assignments and organisation scope.

Required permission checks:
- Main Admin and RTL Staff: global senior administration and match control.
- League Organiser: only competitions where owner_organization_id matches an active approved organisation assignment.
- Club Manager: own organisation's club/player data and own team-sheet submission/publication only.
- Match Official: assigned fixture match control and event recording only.
- Anonymous: published competition/fixture/match data and approved public team sheets only.

Database RLS and RPC checks must agree. Do not treat a hidden button as access control.

Batch 22 identified missing organisation-scoped senior club-manager and league-organiser policies. These must be added and tested before those roles are enabled in the senior workspace.

## 8. UI adapter contract

Create a separate RTL senior module using existing release layout, navigation, auth and Supabase client. Do not import old rtlSeniorQuery/rtlSeniorPost/rtlSeniorPatch or sessionStorage role logic.

Admin/organiser views:
- Senior clubs, players, fixtures and official assignments.
- Compact fixture selector.
- Team-sheet review queue and review history.
- Match control only for authorised scope.

Club Manager view:
- Select own fixture.
- Submit starting XI and substitutes.
- Shirt number, captain and goalkeeper validation before submit.
- Publication toggle, visible only after approval.
- Clear pending/rejected/rectification state.

Match Official view:
- Assigned fixtures only.
- Large score and clock.
- Clear period controls.
- Compact home and away lineups. No pitch graphic.
- Event recording and substitution panel.
- Dedicated penalty shootout panel.

Public view:
- Only published competitions and fixtures.
- Live status, score, phase and clock.
- Events update through realtime subscription with polling fallback.
- Team lineups only when each team sheet is approved and public.
- Crest and mobile layout.
- Do not expose private player contact data or unapproved profiles.

## 9. Build sequence and gates

Gate 1: migration design review. No DB execution.
Gate 2: isolated QA DB provisioned without touching either existing project.
Gate 3: apply migration to isolated QA DB and run schema/constraint tests.
Gate 4: implement server RPCs and RLS. Test every role and forbidden action.
Gate 5: implement UI adapter and run match lifecycle, lineup, event, substitution and shootout tests.
Gate 6: public visibility, realtime and mobile regression.
Gate 7: backup/rollback rehearsal and explicit deployment approval.

Do not start UI writes against current staging tables until the required schema and RPC contract exists.

## 10. Acceptance evidence required

A passing result must include:
- Migration applied to isolated QA only.
- SQL test output for every constraint and transition.
- Role matrix tests including negative cases.
- Event retry test proving no duplicate score increment.
- Clock reload and two-client concurrency test.
- Full lineup and substitution sequence test.
- Shootout round/eligibility/early-clinch test.
- Public/private visibility tests.
- Mobile viewport screenshots or equivalent UI evidence.
- Regression evidence for youth match centre and preserved senior records.

## Batch 31 result

Completed:
- Chose dedicated senior team sheets rather than overloading appearance records.
- Defined server-authoritative match-state and phase transitions.
- Defined substitution, event idempotency and shootout contracts.
- Defined role scopes and public visibility contract.
- Defined release-native UI adapter contract and implementation gates.

Pending:
- SQL migration draft and peer review.
- Isolated QA database.
- RLS/RPC implementation.
- UI implementation.
- Runtime integration and mobile tests.

No source app edits, database writes, migrations or deployment performed.
