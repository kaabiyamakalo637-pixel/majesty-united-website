# RTL Batch 22: Senior Integration Adapter Specification

Status: design specification only. No application or database changes in this batch.
Target branch: qa/rtl-tournament-simulation-2026-12-19
Release baseline: cb0ac5bd3b3edc30ad81129eb10879a51c3c8986
Staging database: rmftoabjghnhqmueyvos

## 1. Existing release authentication contract

The release app authenticates with Supabase Auth and resolves active roles from public.rtl_staff_assignments. The UI supports multiple assignments and lets a user switch workspaces. Organisation-linked club_manager and league_organiser assignments are accepted only when the linked rtl_organizations row is approved. Global roles are main_admin, rtl_staff and match_official.

Senior integration must not introduce the legacy sessionStorage.rtlStaffRole or rtlAccessToken flow. It must use the active assignment selected in the release app and re-check database permissions through RLS.

## 2. Role and scope matrix

| Role | Senior club and player administration | Senior fixture administration | Live match control | Public publication |
|---|---|---|---|---|
| Main Admin | Full | Full | Full | Full |
| RTL Staff | Full | Full | Full | Full |
| League Organiser | Only competitions owned by assigned organisation | Only owned competitions | Organiser controls for owned competitions, subject to assigned match official separation | Owned competitions |
| Club Manager | Only senior club rows linked to assigned organisation | No fixture ownership | Submit own club lineup, no score or event authority | Publish own lineup only |
| Match Official | Read participating clubs and eligible players | Assigned fixtures only, limited fixture fields | Assigned fixture only, events and appearance recording | Match data visible under public competition rules |

Important findings:
- Existing senior RLS policies currently give main_admin/rtl_staff global management.
- Assigned officials have fixture-specific read/update access and can manage appearance rows for their assigned fixture.
- Senior club rows already contain organization_id, but current RLS does not grant scoped club-manager access.
- Senior competition ownership is available through rtl_competitions.owner_organization_id, but current senior policies do not grant scoped league-organiser access.
- Do not grant broader access through client-side role checks alone. Add matching database RLS policies and validate organisation ownership.

## 3. Canonical modern senior data mapping

| Legacy concept | Modern staging target | Adapter rule |
|---|---|---|
| competition_category_id / season_year | rtl_senior_fixtures.competition_id, joined to rtl_competitions and rtl_seasons | Read season metadata from competition.season_id. Do not write legacy columns. |
| referee_user_id | assigned_official_user_id | Resolve only active match_official staff users. |
| rtl_senior_match_lineups | rtl_senior_player_match_appearances | Existing started/minutes fields cover participation only. Additional lineup metadata is required. |
| match_started_at / elapsed_seconds | Not present on modern senior fixture | Add reviewed clock-state fields or a dedicated match-state table. Do not store clock state in match_report. |
| client_event_id | Not present on modern senior events | Add an idempotency key with a unique constraint scoped to fixture, or provide a transactional event RPC. |
| legacy status values | rtl_senior_fixtures.status | Extend the allowed state model before UI writes new phases. |

## 4. Matchday schema requirements

The current rtl_senior_player_match_appearances table has fixture_id, club_id, player_id, started and minutes_played. It enforces one appearance per player per fixture and validates that the club and player belong to the fixture.

It does not store shirt number, captain, goalkeeper, display order, substitution on/off linkage or explicit public-lineup approval. Before implementing the UI, choose one reviewed design:
- Extend appearances with shirt_number, is_captain, is_goalkeeper, display_order and publication/review fields, while retaining the existing unique fixture/player key.
- Or add a dedicated senior fixture team-sheet parent and player selection child model, preserving appearances as statistical records.

Preferred direction: dedicated team-sheet model if team-level approval and publication need separate state. This avoids overloading statistical appearances with submission workflow.

Required safeguards:
- Exactly 11 starters per submitted team sheet.
- No duplicate player in a fixture or across the two team sheets.
- Shirt numbers unique within each club's submitted matchday squad.
- Captain and goalkeeper must be starters.
- Every selected player must be approved and belong to the relevant senior club.
- Substitutions must reference an active player and an eligible replacement, reject duplicate off/on operations, and update participation consistently.
- Public lineups must require team publication and approved competition/fixture visibility.

## 5. Match clock and phase model

The current senior fixture status check permits draft, scheduled, live, half_time, completed, postponed and cancelled. It excludes pause, normal-time end, extra-time and penalties states used by the legacy senior module.

The modern senior fixture also lacks clock anchor and elapsed-time fields. Before UI integration, define a durable state model that supports:
- scheduled
- first_half
- paused
- half_time
- second_half
- normal_time_end
- extra_time_first_half
- extra_time_half_time
- extra_time_second_half
- extra_time_end
- penalties
- completed
- postponed
- cancelled

Clock storage must be server-readable and restart-safe. Store elapsed seconds, running/paused state, current period, period duration and a timestamp anchor. The UI should derive display time from server state and stop at configured period limits. Do not rely on a browser interval as the source of truth.

## 6. Event integrity

Current senior event validation ensures fixture clubs and player club ownership. Existing event types include goal, own_goal, penalty_goal, yellow_card, red_card, second_yellow, substitution and penalty_missed.

Before integrating events:
- Add an idempotency key and unique index, or use a transactional RPC that guarantees one event write and one score update.
- Ensure own goals credit the opposing club in score calculations.
- Prevent duplicate score increments on retries and refreshes.
- Validate event phase and assigned official.
- Permit event entry during extra time and penalties where appropriate.
- Keep penalty shootout kicks distinct from normal match events, with ordered kick sequence and eligibility checks.
- Preserve event minute and added-time minute separately.

## 7. Public visibility

Existing public senior fixture policy permits scheduled, live, half_time, completed and postponed only, and requires a published competition. Public event policy permits live, half_time and completed only. Extra-time and penalties are currently hidden by these policies.

A reviewed policy change must make all intended live phases visible while retaining the published-competition condition. Team-sheet visibility must additionally require team publication approval. Do not make all senior tables public.

## 8. Implementation sequence

1. Add senior RLS policies for organisation-scoped club managers and league organisers.
2. Add reviewed senior team-sheet and match-state schema.
3. Add event idempotency and transactional score updates.
4. Extend phase validation and public visibility policies.
5. Implement a release-native adapter using Supabase Auth, active staff assignments and modern table names.
6. Implement senior team management, lineups, official match control and public match display.
7. Run role-isolation, duplicate-event, clock-recovery, substitution, shootout and public-visibility tests.

## 9. Acceptance tests

- A club manager from organisation A cannot read or change organisation B's senior players or club.
- A club manager cannot change fixture score, status, official assignment or match events.
- A league organiser can manage only fixtures and senior clubs for competitions owned by their assigned organisation.
- An official can update only assigned fixtures and cannot change fixture identity, clubs, venue, competition or assigned official.
- An official can record events only for their assigned fixture.
- A non-assigned official cannot access the fixture's private matchday data.
- A retry of the same event does not create a second event or increment the score twice.
- Clock state survives page reload and a second device.
- Extra-time and penalty phases are visible publicly only when the competition is published.
- A private or unapproved team sheet remains hidden publicly.
- Existing youth matchday flows and legacy senior history remain unchanged.

## 10. Batch 22 result

Completed:
- Mapped release authentication and workspace switching.
- Mapped modern senior RLS scope and identified missing club-manager and league-organiser policies.
- Mapped legacy senior concepts to modern tables.
- Specified matchday, clock, event-integrity and public-visibility requirements.
- Defined role isolation and acceptance tests.

Not performed:
- No source-code changes.
- No SQL migration.
- No writes to either Supabase project.
- No deployment.
- No runtime test, because this is a design-only batch and no isolated QA database has been provisioned.
