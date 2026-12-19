# RTL Batch 48: Qualification Management UI

Status: QA branch UI implementation committed. No Supabase migration executed.

## Implemented in rtl/index.html
- Organiser qualification settings panel for active group-stage plus knockout age categories.
- Configurable qualifiers per group, 1 to 5.
- Configurable best third-place qualifier count, 0 to 16.
- Optional third-place match setting.
- Settings save through the proposed `rtl_knockout_qualification_rules` table and then read back for verification.
- Qualification preview from existing group-aware organiser standings and completed results.
- Explicit notice when best-third comparison is configured because the preview does not yet rank third-place teams across groups.
- Graceful fallback if the proposed qualification table is not installed. Existing organiser fixtures and standings remain available.

## Boundaries
- No automatic fixture generation.
- No hardcoded qualification policy.
- The UI does not calculate or assign best third-place qualifiers.
- The draft table is not present in current live staging because the migration remains unexecuted. Save/readback is therefore pending until an isolated database test is available.

## QA status
- Source committed and fetched back from GitHub.
- Static source checks: panel, rule fields, upsert, readback verification, missing-table fallback and preview.
- Browser execution and responsive mobile interaction tests not run.
- No Supabase changes.
- No production deployment.


## Batch 49 extension: Qualification ranking preview
The preview now:
- selects the configured number of direct qualifiers from each group;
- collects each group's next-ranked team as a best-third candidate;
- ranks best-third candidates by points, goal difference, goals scored, then team name;
- displays direct qualifiers and best-third qualifiers separately;
- reports the total number of qualifiers and whether it maps to a 4, 8 or 16-team bracket.

### Tie-break limitations
The current organiser group table ranks by points, goal difference, goals scored and team name. It does not calculate head-to-head or fair-play data. The rule table's configurable tiebreak_order is not yet applied by the UI. The preview must therefore be treated as a provisional ranking until those additional tie-break inputs and deterministic rules are implemented.

### Verification
Source-level checks cover direct group selection, third-place candidate selection, best-third sorting, total bracket count and explicit bracket-size validation. Synthetic test cases are documented in the Batch 49 report. No browser or database runtime tests were run.


## Batch 50: League-phase format foundation

Read-only inspection of the newer staging database confirmed that `rtl_competition_age_categories.competition_format` currently permits only `league`, `group_stage`, `knockout` and `group_stage_knockout`. Its group-count constraint also needs extension for a league-phase value.

The organiser selector now displays `League phase + knockout` as disabled and clearly marked database support pending. This prevents organisers selecting a format which the current database rejects.

### Migration draft for review only
```sql
begin;
alter table public.rtl_competition_age_categories
  drop constraint if exists rtl_competition_age_categories_competition_format_check;
alter table public.rtl_competition_age_categories
  add constraint rtl_competition_age_categories_competition_format_check
  check (competition_format = any (array[
    'league'::text,'group_stage'::text,'knockout'::text,
    'group_stage_knockout'::text,'league_phase'::text
  ]));
alter table public.rtl_competition_age_categories
  drop constraint if exists rtl_competition_age_categories_group_count_check;
alter table public.rtl_competition_age_categories
  add constraint rtl_competition_age_categories_group_count_check
  check (
    (competition_format in ('group_stage','group_stage_knockout')
      and group_count between 2 and 16)
    or
    (competition_format in ('league','knockout','league_phase')
      and group_count is null)
  );
rollback;
```
Not executed. It remains a review draft, not an applied migration.

### Remaining league-phase work
- Single combined standings table.
- Opponent allocation and balanced home/away fixtures.
- No repeat opponents in the league phase.
- Fixture generation and schedule validation.
- Tie-break rules and qualification places.
- Direct round-of-16 qualification and configurable play-off bracket.
- Tests for postponed, abandoned and incomplete fixtures.


## Batch 53: League-phase standings and qualification preview

### Implemented
- Added a shared league table calculator using played, won, drawn, lost, goals for, goals against, goal difference and points.
- League-phase preview now shows current standings from existing fixtures.
- Added organiser preview inputs for direct qualification places and play-off places.
- Teams receive a preview route: direct qualification, play-off or outside qualification places.
- Uses the competition's configured points for a win.
- Standings now recognise completed, full_time and finished fixture statuses. Scheduled fixtures remain excluded.

### QA
- Source checks passed for table calculation, completed status handling, configured points, qualification inputs and route labels.
- Synthetic test passed for full_time/completed/finished inclusion, scheduled exclusion, configurable win points and deterministic points/GD/GF/name ordering.
- Existing staging data inspection confirmed the database currently contains a full_time fixture, so the prior completed-only standings filter omitted at least one valid completed result. The source now includes full_time.

### Limitations
- Head-to-head and fair-play are not included.
- Qualification inputs are preview-only, not persisted.
- Standings preview depends on league_phase format becoming selectable after a reviewed schema migration.
- No browser runtime or mobile test was run.
- No database changes and no production deployment.


## Batch 54: League-phase play-off bracket mapping

### Implemented
- Added seeded play-off pairing from the league table.
- Highest play-off seed faces lowest play-off seed, then the next-highest faces the next-lowest.
- Direct qualifiers remain separate from play-off qualifiers.
- For the standard 8 direct plus 16 play-off configuration, the preview maps the eight direct qualifiers against the eight play-off winners in a round-of-16 pathway.
- Default preview settings are now 8 direct qualifiers and 16 play-off qualifiers.

### Synthetic test
Twenty ranked teams:
- Direct qualifiers: positions 1-8.
- Play-off qualifiers: positions 9-24.
- Play-off pairings: 9 v 24, 10 v 23, 11 v 22, 12 v 21, 13 v 20, 14 v 19, 15 v 18, 16 v 17.
- Round-of-16 mapping: direct seed 1 faces play-off winner 8, seed 2 faces winner 7, through seed 8 facing winner 1.
- No teams outside the configured 24 qualification places are included.

Result: PASS for the standard 8+16 mapping.

### Limits
- Bracket preview only. No knockout fixtures are created.
- The standard round-of-16 mapping is implemented only for 8 direct plus 16 play-off places. Other totals require an explicit bracket policy.
- Tie-breaks still use points, goal difference, goals scored and team name. Head-to-head and fair-play remain pending.
- No browser/mobile runtime tests, database writes or deployment.


## Batch 55: Flexible organiser qualification settings

### Implemented in the league-phase preview
- Direct qualification places are configurable from zero upwards.
- Play-off places are configurable independently, up to 100, and are validated against the actual ranked team count.
- Supports competitions with different team totals. No fixed 24-team assumption remains in the qualification helper.
- Supports two organiser-selected pairing methods: highest seed versus lowest seed, or adjacent seeds.
- Supports an odd number of play-off qualifiers by assigning the highest-ranked play-off team a bye.
- Supports zero play-off places when teams qualify directly.
- Rejects a single play-off place and rejects qualification totals exceeding the ranked teams.

### Validation
- Source checks cover configurable limits, both pairing methods, bye handling, zero play-offs, team-count bounds and preview-only behaviour.
- These are source-level checks. No browser runtime test was performed.

### Access and persistence
- The current panel is the League Organiser preview. Main Admin access to the same settings is not yet verified.
- Settings are preview inputs only. They are not persisted to the database.
- Actual bracket fixture creation, leg configuration, and round-by-round advancement remain pending.
- League-phase format remains blocked by the existing database competition-format constraint. No database changes were made.


## Batch 56: Qualification management access entry points

### Implemented
- Added a Qualification and Play-offs shortcut to the Main Admin dashboard.
- Added a Qualification and Play-offs shortcut to the League Organiser dashboard.
- Added an anchor to the existing organiser qualification panel so the dashboard shortcut targets the actual controls.
- Main Admin panel identifies central oversight and authority. The actual shared configuration editor is not yet consolidated.

### QA
- Source checks confirm both dashboard shortcuts, the Main Admin authority panel, organiser panel anchor, existing organiser save/readback code and organiser competition scoping.
- These are source-level checks only. No browser or role-session runtime tests were performed.

### Pending
- Main Admin panel still does not contain the full qualification editor.
- The organiser editor still uses the existing qualification rules table, with no Main Admin shared editor.
- Shared permission enforcement and conflict/lock rules require a reviewed database design and runtime role tests.
- No database changes, migration execution or production deployment.


## Batch 57: Central Main Admin qualification editor

### Implemented
- Main Admin dashboard qualification shortcut now opens a populated central editor.
- Main Admin and RTL Staff load active group-stage knockout categories across the RTL competition set.
- Central editor reads and writes the same `rtl_knockout_qualification_rules` rows used by the League Organiser editor.
- Central editor supports qualifiers per group, best third-place qualifiers and third-place match setting.
- Saves perform a readback check and report whether the returned values match.
- Organiser editor remains scoped to competitions available to that organiser.

### QA
- Source-level checks cover admin role activation, central panel visibility, active category loading, shared rule table, role guard, save/readback and both workspace shortcuts.
- No live role-session or browser test was run.

### Security and persistence limits
- The client-side role guard is a UI safeguard, not a replacement for database RLS.
- Database enforcement for Main Admin versus League Organiser writes has not been verified. Do not treat cross-workspace permissions as security-tested.
- League-phase direct/play-off settings remain preview-only and are not persisted by this editor.
- No database changes, migrations or production deployment.


## Batch 58: Qualification rules database permission review

### Staging evidence
Read-only inspection of newer staging project `rmftoabjghnhqmueyvos` found:
- `public.rtl_knockout_qualification_rules` does not exist yet. Therefore no table grants, RLS state or policies currently exist for it.
- The Batch 47 migration draft creates the table but did not enable RLS or define access policies.
- `rtl_competition_age_categories` already has RLS policies for Main Admin and League Organiser. The organiser policy resolves ownership through `rtl_competitions.owner_organization_id`.
- `rtl_is_league_organiser_for_organization(uuid)` checks the authenticated user's active `rtl_staff` row, role `league_organiser`, matching organisation ID, and approved organisation status. It is SECURITY DEFINER with pinned `search_path = public, pg_temp`.
- `rtl_is_competition_manager()` delegates to the active staff-role helper for Main Admin and RTL Staff.
- `rtl_competitions.owner_organization_id` has a foreign key to `rtl_organizations.id`.

### Implemented in QA migration draft only
The Batch 47 migration draft now includes:
- RLS enabled on the proposed qualification rules table.
- Explicitly removes anon and authenticated table privileges, then grants authenticated SELECT, INSERT and UPDATE only.
- SELECT policy for Main Admin/RTL Staff globally and League Organisers only for their approved organisation's competitions.
- INSERT policy with the same ownership check.
- UPDATE policy with both USING and WITH CHECK, preventing an organiser from moving a rule row to a competition outside their organisation.
- No DELETE policy or DELETE grant.
- No changes to existing helper functions or existing staging policies.

### Security assessment
The ownership path is grounded in the live schema and existing role helpers. The proposed policies follow the same organisation ownership model as `rtl_competition_age_categories`. The helper definitions inspected use SECURITY DEFINER and pinned search paths. No recursive lookup of the qualification table is involved.

### QA status and limits
- Read-only database catalog inspection completed.
- Migration draft updated and committed to isolated GitHub QA branch.
- No SQL migration was executed. The qualification rules table remains absent from staging.
- No authenticated role-session tests were run. Cross-organisation denial, Main Admin global access, RTL Staff global access and organiser own-organisation access remain unverified at runtime.
- The organiser editor's save/readback remains unavailable until the proposed table is installed in an isolated database environment.
- No production deployment or database changes.


## Batch 59: Wider competition-management permission review

### Key finding
Read-only inspection of the newer staging database found effective TRUNCATE privileges for both `anon` and `authenticated` on:
- `rtl_competition_age_categories`
- `rtl_competition_groups`
- `rtl_competition_results`

TRUNCATE bypasses row-level security. These privileges are unnecessary for browser/API roles and represent a high-priority database permission defect. The ACL inspection confirmed explicit grants to anon and authenticated, not merely a misleading aggregate grant listing.

### Other table findings
- `rtl_competitions`: RLS scopes organiser management through `rtl_can_manage_competition` and owner organisation. The WITH CHECK prevents an organiser assigning a competition to an organisation they do not manage.
- `rtl_fixtures`: organiser ALL policy scopes both USING and WITH CHECK through the owning competition. Main Admin/RTL Staff also have a manager policy. Assigned officials have a separate update policy.
- `rtl_competition_groups`: organiser ALL policy scopes through the age-category and competition owner. Main Admin policy is global.
- `rtl_competition_entries`: management is scoped through `rtl_can_manage_competition`.
- `rtl_teams`: team management has separate Club Manager, Main Admin/RTL Staff and competition-management policies. Club Manager helper checks active assignment and approved organisation.
- Authenticated DELETE is granted on several management tables, but RLS still scopes row operations. Product intent for organiser deletion versus archival was not established, so no DELETE policy changes were drafted in this batch.

### Helper review
The inspected helpers `rtl_can_manage_competition`, `rtl_is_league_organiser_for_organization`, `rtl_is_club_manager_for` and `rtl_can_manage_club_team` use SECURITY DEFINER with pinned search paths. Their ownership checks are tied to active staff records and approved organisations.

### Remediation draft
Added a review-only SQL statement to revoke TRUNCATE from anon and authenticated on the three affected tournament tables. This does not alter row-level policies or service-role privileges.

### QA and limits
- Read-only catalog, RLS policy, helper definition and effective privilege inspection completed.
- Remediation added to the isolated QA migration draft only.
- No SQL executed and no database changed.
- No live impersonated-role tests performed.
- Organiser row-level cross-organisation denial remains unverified at runtime.
- No production deployment.


## Batch 60: Match events, lineups, substitutions and shootout access

### Architecture boundary
The newer staging project contains two match architectures:
- Modern public-schema youth tables: `rtl_fixtures`, `rtl_match_events`, `rtl_fixture_team_sheets` and related tables.
- Separate `rtl_app` tables: `fixtures`, `match_lineups`, `match_events`, `match_substitutions`, `match_shootout_kicks`.

The release candidate's senior architecture work is based on the public schema. The `rtl_app` schema must not be merged into it without confirming which application path is still active.

### Findings in public schema
- Fixture team sheets and their player rows have RLS policies for club managers/staff, assigned officials and owning League Organisers.
- Match events have manager, assigned-official insert and owning-organiser policies.
- Team-sheet review history has RLS enabled but no policies or API DML grants in the inspected catalog.
- Public-schema fixture, event and team-sheet tables retain authenticated DELETE grants. RLS scopes row access, but the product's deletion-versus-cancellation policy still needs explicit confirmation.
- TRUNCATE grants were observed on some public match tables and need inclusion in the privilege remediation review.

### Findings in rtl_app
- `match_events`, `match_lineups`, `match_substitutions` and `match_shootout_kicks` have public SELECT policies with `USING (true)`. This exposes rows for unpublished fixtures if the table is queried directly.
- Club Manager and Match Official write policies rely on a global role check from `rtl_app.current_user_role()`. They do not bind the user to a specific team or assigned fixture in the policy expression.
- `user_profiles` contains only user_id, role, active status and created_at. It does not provide an organisation or team mapping.
- `match_lineups` has overlapping role policies. The broad role-only policy means the staff-only policy does not narrow the effective access because permissive policies combine with OR.
- The `rtl_app` tables have no anon/authenticated TRUNCATE privileges in the inspected set.

### Draft added
Added review-only public SELECT policies to restrict anon visibility of events, substitutions and shootout kicks to published fixtures. Lineup visibility is similarly restricted to published fixtures. No writes or migrations were executed.

### Important pending security work
- Confirm whether `rtl_app` is still used by the active release candidate.
- Establish authoritative club-to-user and official-to-fixture mapping before replacing broad write policies.
- Test Main Admin, RTL Staff, Club Manager and Match Official with separate authenticated sessions.
- Decide whether unpublished lineup visibility is controlled by fixture publication or a separate team-sheet publication flag.
- Verify whether public live data should be visible only when the fixture itself is published.

### QA status
- Read-only policy, grant and column inspection completed.
- Draft source checks pending.
- No DB changes or runtime role tests.
- No production deployment.


## Batch 61: Match clock, event persistence and public live synchronisation

### Database findings
Read-only inspection of newer staging project `rmftoabjghnhqmueyvos` confirmed:
- `rtl_fixtures` stores `clock_elapsed_seconds`, `clock_started_at` and `match_period`.
- `rtl_senior_fixtures` has no equivalent clock columns in this schema.
- `rtl_fixtures`, `rtl_match_events`, `rtl_fixture_team_sheets` and `rtl_fixture_team_sheet_players` are not members of `supabase_realtime`.
- No database trigger on youth fixtures or match events was found that provides atomic event/score reconciliation. Existing triggers validate fixture teams and match-event payload references.

### Release candidate source findings
- The app computes the displayed clock from stored elapsed seconds plus the timestamp delta. This avoids requiring a database write every second.
- Organiser clock actions persist elapsed seconds, start timestamp, match period and fixture status to `rtl_fixtures`.
- Public match detail synchronises clock data by direct database read and refreshes events and lineups on a three-second polling interval while the detail panel is open.
- The homepage independently polls active fixture clock/status data every three seconds.
- A one-second local interval updates visible clock text. It does not provide server-side realtime delivery.
- Event recording inserts into `rtl_match_events`. Goal-related event handling then reads the current fixture score and issues a separate score update. These are separate client requests, not one database transaction.
- No idempotency key is visible in the event insert payload. A retry after an uncertain network result risks duplicate event rows.
- Clock and score updates use direct table updates rather than a transactional match-state RPC.

### Risks
1. Public updates depend on polling. There is no Supabase Realtime publication path for the inspected public match tables.
2. Event insertion and score update are not atomic. A successful event insert followed by a failed score update leaves timeline and scoreboard inconsistent.
3. Retrying a timed-out event insert may duplicate an event because the current client payload does not carry a unique idempotency token.
4. Concurrent officials or organisers can overwrite a score based on stale reads because score changes are read-modify-write requests from the browser.
5. Senior fixtures in the modern public schema do not share the youth clock columns. Senior live clock support remains a separate architecture requirement.

### Work completed
- Completed source inspection of clock transition handler, clock display calculation, public clock sync, homepage polling and event insert/score update path.
- Completed read-only database inspection of clock columns, triggers and realtime publication membership.
- Recorded all findings in this QA report.
- No application code or database schema changed in this batch because the safe transactional replacement requires a verified active senior/youth event RPC contract and integration test environment.

### QA classification
- Static source inspection: completed.
- Database catalog inspection: completed.
- Browser clock-transition tests: not run.
- Network retry and concurrent event tests: not run.
- Realtime delivery test: not run. Catalog confirms the inspected tables are not in the realtime publication.
- Database atomicity: not present in the inspected client flow.
- Production readiness for concurrent live match operations: not verified.


## Batch 62: Atomic match events, duplicate protection and live delivery

### Implemented in the isolated QA branch
- Replaced the client-side event insert followed by a separate score read/update with a single call to `public.rtl_record_match_event_atomic`.
- Added a stable client-generated UUID idempotency key. The browser retains the key after a failed response and reuses it when the same event is retried. Changing the event payload generates a new key.
- Draft RPC locks the fixture row, validates the idempotency key, inserts the event and updates the relevant score in the same transaction.
- Duplicate retries return the original event and do not increment the score again. Reuse of a key for a different payload is rejected.
- Draft adds a partial unique index on `rtl_match_events.client_event_id`.
- Added `event_second` storage and wired event seconds from the live clock into the RPC and public timeline. Timeline format is now minute:second.
- Added public Supabase Realtime subscriptions for fixture and event changes. Existing three-second polling remains as fallback.
- The RPC is drafted as SECURITY INVOKER so existing RLS policies remain in force.

### Commits
- UI atomic RPC integration: `a57a221b3017a259b101fc4b1795c01da04fca5a`
- RPC migration draft: `6d7f9b8335fbbedac0f69585925e264199ca2d09`
- Event seconds and Realtime client: `8393707235ea043fca8bed26ca17aa3e5342e7de`
- Migration extension: `50ebcf57eae7128b6b5385fd48ef5ee2ad3d11bf`
- Score refresh and RPC signature corrections: `dad976a892ec684b24a028cff6d48c9a8c82d7d3`, `da4a7351db1be0e9a15c5ff35dec418f721a1b8c`

### Verification
- Static source checks confirmed RPC call, stable retry key, event-second parameter, event-second timeline read/render, fixture and event Realtime subscriptions, unique index, SECURITY INVOKER, atomic fixture score update and publication draft.
- The migration has not been executed. No database was changed.
- Browser tests, authenticated role-session tests, concurrent event tests, network-loss retry tests and actual Realtime delivery tests remain pending.
- The app-side fix depends on applying and validating the migration draft before use. Until then, the RPC and new columns do not exist in the database, so the updated event-save path is not deployable.
- The existing role policies must permit the caller to insert the event and update the fixture score. This has not yet been proven in authenticated sessions.


## Batch 63: Public live event updates, player photos and team crests

### Live event delivery
- Retained the Supabase Realtime subscriptions for public fixture and match-event changes. Staff, organisers and assigned officials write to the same public match tables, so permitted changes trigger the public match centre refresh.
- Retained three-second polling as a fallback if Realtime is disconnected or unavailable.
- The live match refresh now reloads event timeline, line-ups and team crests.

### Team crests
- Match detail scorecard now loads each fixture team's `crest_url` and displays the crest beside the team name.
- Public line-up headers and event timeline team headers also display the crest.
- Existing public `rtl-team-crests` bucket and crest URL approach are reused. No new storage service or bucket was created.

### Player photos and privacy
- Public line-up and event queries now request the player photo path, profile-publication approval, date of birth and guardian-consent timestamp.
- The UI requests a one-hour signed URL from the existing private `rtl-player-photos` bucket only when the profile is approved and the player is an adult or guardian consent is recorded.
- Signed URLs are cached in memory to avoid requesting a new URL on each three-second live refresh.
- The migration draft adds a storage SELECT policy scoped to approved player profiles appearing in approved, public line-ups for published fixtures. The private bucket remains private.
- No photo is shown when the profile approval or consent condition fails.

### QA classification
- Static source checks: passed for Realtime refresh, polling fallback, crest rendering, signed-photo URL flow, approval/consent gating and storage-policy scope.
- Database migration: draft only, not executed.
- Browser image rendering and signed URL access tests: pending.
- Anonymous/authenticated storage policy tests: pending.
- Realtime event delivery under live staff/organiser sessions: pending.
- No database changes or deployment were performed.


## Batch 64: Public player-photo and live-event permission hardening

### Changes committed
- Replaced approximate 365.2425-day age calculation with calendar birthday logic in both public lineup and event rendering. The browser gate now matches the database policy's 18th-birthday rule.
- Public substitution timeline entries now display consent-approved photos for both the player coming on and the player going off when those player records are available.
- Made the two Realtime publication additions conditional on current publication membership. Reapplying the review draft no longer fails solely because either table is already published.
- Tightened the proposed private-photo SELECT policy. It requires an exact non-empty stored path, public profile approval, adult status or guardian consent, an approved public team sheet, and a published fixture and competition.
- Kept the photo bucket private. Public delivery still depends on the signed URL request being authorised by the proposed storage SELECT policy.

### Read-only database findings
- anon has table-level SELECT on public.rtl_players. Existing RLS includes a public policy limited to players in approved, public team sheets for published fixtures and competitions.
- Existing storage policies permit authenticated club managers and RTL staff to read private player photos. No public player-photo SELECT policy exists in the inspected staging database.
- The inspected schema contains the columns and relations referenced by the proposed storage policy.
- The publication membership check needs a separate read-only confirmation before any future migration review. No publication change was made.

### Verification
- 7/7 source assertions passed after fetching the committed HTML and SQL draft back from GitHub.
- Verified calendar-age helper, removal of approximate age arithmetic, both substitution-player photo paths, event photo rendering, conditional Realtime publication statements, private-photo policy gates and retained rollback.
- No browser runtime test, anonymous signed-URL test, authenticated role test or live Realtime delivery test was run.
- No SQL was executed as a migration. No database, production branch or Cloudflare deployment was changed.

### Outstanding
- Test signed photo URLs as anon and authenticated roles after the policy is installed in an isolated database.
- Confirm supabase_realtime membership and publication privileges before applying any publication DDL.
- Confirm the rtl_players RLS policy and storage policy interaction with actual anon sessions.
- Browser-test lineup and event photo layout on narrow mobile screens.


## Batch 65: Live match refresh reliability

### Changes committed
- Public match refreshes now queue one follow-up refresh when a Realtime or polling event arrives during an active refresh. This prevents an update arriving during an in-flight request from being silently discarded.
- Each refresh captures its fixture ID before loading the timeline, lineups, crests and visible statistics.
- Realtime subscription status is tracked. Successful subscription triggers a fresh homepage fixture sync and an open-match refresh.
- Channel errors, timeouts and closure are logged. The existing three-second polling fallback remains active.
- Returning to the browser tab triggers a homepage sync and refreshes the open match.
- Event notifications remain scoped to the currently open fixture.

### Read-only database finding
- Neither public.rtl_fixtures nor public.rtl_match_events currently appears in the supabase_realtime publication on the inspected newer staging project.
- No publication DDL was executed. The Realtime path is therefore implemented in the client but not operationally verified against this database.
- Three-second polling remains the active fallback.

### Verification
- 9/9 source assertions passed after fetching the committed HTML from GitHub.
- Verified queued refresh state and drain, fixture capture, Realtime status handling, error fallback, visibility resume refresh, polling fallback and fixture-scoped event filtering.
- No browser runtime, multi-event race test, reconnect test or real-time delivery test was run.
- No database changes or deployments were made.

### Outstanding
- Add the two tables to the Realtime publication only after migration review and explicit approval.
- Test concurrent fixture and event notifications in a browser session.
- Verify Realtime reconnect behaviour and polling operation during network loss.
- Confirm public event and lineup refresh permissions with anon and authenticated sessions.

## Batch 66: Match event detail, assists, player ratings and compact line-ups

### User requirements from visual references
- Record match events with clear player attribution and match time.
- Record goals and link an assisting player.
- Give authorised match staff and competition organisers a player rating workflow.
- Display player ratings beside player names in public line-ups.
- Remove the full-pitch presentation. Keep compact team line-up lists.

### Implemented in the QA branch
- Added an optional assist selector to normal goal recording.
- The scorer and assister must be different players.
- The assisting player is stored in the existing related_player_id field. No new match-event column is needed for assists.
- The existing atomic event RPC receives the assister ID, so its idempotency payload includes the assist.
- Admin and public event timelines identify the scorer and assist.
- Added a Ratings tab to the Match Events workspace.
- The rating editor loads both teams' saved matchday players and existing ratings.
- Staff enter ratings from 1.0 to 10.0 in 0.1 increments.
- Ratings save per fixture and player. Repeated saves update the same rating instead of creating duplicates.
- Public line-ups display the saved rating beside each player.
- Full-pitch presentation is hidden. Team line-up lists remain available.

### Review-only database draft
- Added public.rtl_match_player_ratings.
- Unique constraint: one rating per fixture and player.
- Rating constraint: 1.0 to 10.0.
- Public SELECT is limited to published fixtures in published competitions.
- INSERT and UPDATE are limited to competition managers, assigned youth officials and authorised competition organisers.
- Every rating records the staff user who submitted it.
- Migration remains review-only and ends with rollback. It has not been executed.

### Verification
- 17/17 source assertions passed after fetching the committed HTML and SQL draft from GitHub.
- Verified assist selector, fixture lineup options, scorer/assister validation, atomic RPC parameter, admin/public assist display, rating controls, load/save functions, upsert, public rating lookup, rating badge, full-pitch suppression, rating schema, range constraint, role policies and rollback.
- No browser runtime test or role-session test was run.
- Rating persistence and public rating display remain pending until the migration is applied to an isolated QA database.
- Existing match event storage and atomic RPC are also not installed in the inspected newer staging database. Event recording remains pending until the event foundation migration is reviewed and applied in an isolated QA database.
- No database changes or production deployment were made.

### Outstanding
- Test goal plus assist saves and idempotent retries against the installed atomic RPC.
- Test own goals, penalty events, cards and substitutions end to end.
- Verify organisers, RTL staff and assigned officials can save ratings, while unauthorised accounts are rejected.
- Verify public visitors only see ratings for published fixtures.
- Browser-test compact line-ups and rating badges on mobile.
## Batch 67: Match event integrity and single-write score updates

### Live database inspection, read-only
- Inspected the newer staging database event table, constraints and RLS policies. No data or schema was changed.
- Existing rtl_match_events permits the eight expected event types: goal, own_goal, penalty_scored, penalty_missed, penalty_saved, yellow_card, red_card and substitution.
- Existing event rows have no client_event_id or event_second columns. The atomic event migration remains pending.
- Existing RLS includes public reads for published fixtures, competition manager writes, assigned official inserts and organiser management for owned competitions.

### Implemented in the QA branch
- Extended the review-only atomic RPC draft with strict event-type, fixture-team, player team-sheet and event-time validation.
- Goal assists must be a different player on the scoring team.
- Substitutions must reference two different players on the same team. Database checks reject a player already on the pitch coming on and a player not currently on the pitch going off.
- Existing fixture row locking and client event idempotency remain in place.
- Penalty shootout goals no longer increment the regulation/extra-time fixture score. The RPC distinguishes shootout penalty events by their explicit shootout note.
- Routed the League Organiser event form through the atomic RPC. Removed its former separate score read and score update path.
- Routed organiser shootout kicks through the same atomic RPC.
- Added the optional assist selector to the organiser event form.
- Match event lists now sort by minute, added time, seconds and creation time.
- Audited the app source. No direct rtl_match_events insert calls remain. The three active event save paths use the atomic RPC.

### Verification
- Read-only inspection of the staging database table constraints and RLS policies completed.
- Source audit confirms no direct rtl_match_events insert remains.
- Verified organiser event form and shootout handlers call rtl_record_match_event_atomic.
- Verified assist and substitution parameters, event type validation, team-sheet membership checks, substitution active-state checks, shootout score exclusion and timeline ordering in source.
- No database migration was executed. No live event writes were performed.
- No browser, authenticated role-session or end-to-end tournament tests were run.

### Outstanding
- Apply the reviewed event foundation to an isolated QA database only after migration review and policy checks.
- Test simultaneous duplicate submissions, retry after network loss and mismatched idempotency payloads.
- Test organiser, RTL staff and assigned official permissions against actual sessions.
- Test a complete match with goals, own goals, assists, cards, substitutions, extra time and shootout. Confirm regulation score and shootout score remain separate.
- Reconcile old fixtures whose scores were manually entered or whose event history predates atomic score updates.