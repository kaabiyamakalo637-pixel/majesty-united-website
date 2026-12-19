# RTL Batch 27: Tournament Simulation Readiness and Integration Audit

Status: audit complete. Simulation not executed because no isolated QA database is available.
QA branch: qa/rtl-tournament-simulation-2026-12-19
Release baseline: release/rtl-stable-2026-12-16
Staging database inspected read-only: rmftoabjghnhqmueyvos

## 1. Scope

This batch consolidates the competition integrity and standings findings into a simulation readiness assessment. It traces the release app's public data and standings paths, checks database functions and RLS policies, and defines the required end-to-end tournament simulation gates.

No SQL writes, migrations, app source edits, test data inserts or production actions were performed.

## 2. Confirmed release source behaviour

- loadCompetitions reads public.rtl_competitions and related category, season and edition data.
- refreshPublicData reads active public.rtl_teams and public.rtl_fixtures and maps them into the app's browser-local fixture model.
- The inspected public refresh path does not read public.rtl_youth_standings or public.rtl_competition_results.
- renderStandings(league) reads getData(), filters data.teams and data.fixtures from the browser-local store, calculates table rows in JavaScript and awards 3 points for wins and 1 for draws.
- The inspected standings renderer sorts by points, goal difference, goals scored and team name. It does not implement head-to-head tie resolution.
- The release source contains no references to rtl_competition_results, rtl_competition_ppr_settings or qualifying_positions.
- The inspected source contains no fixture-generation RPC call for league or group-stage scheduling.

Conclusion: official standings, competition result records, PPR configuration and qualification are not integrated into the inspected release app path. The standings page must not be treated as a verified database-backed official table.

## 3. Confirmed database state and controls

- rtl_youth_standings aggregates full-time published fixtures across each competition and does not separate group or age-category tables.
- It hardcodes 3 points for a win even though rtl_competitions.points_for_win exists.
- rtl_competition_ppr_settings has configurable promotion, playoff, relegation and qualifying-position fields, but no rows currently exist.
- No dedicated database function for qualification, promotion, relegation or fixture generation was found in the targeted function inventory.
- rtl_competition_results has public read access for published competitions. The table currently has zero rows.
- rtl_fixtures has manager and organiser write policies, official read/update policies and public read limited to published fixtures in published competitions.
- rtl_competition_groups has manager and organiser write policies and public read limited to active groups in active age-category links within published competitions.
- PPR settings are publicly readable for published competitions. Do not put private operational notes or unpublished planning details in that table.

## 4. Simulation cannot be certified against current staging data

Current staging inventory is only two fixtures, five teams, six competition entries and zero competition result rows. The database is not a disposable QA environment. Do not insert synthetic tournament data into it.

No isolated database branch or disposable QA database has been verified. The GitHub QA branch isolates source documentation only. It does not isolate Supabase data.

Therefore, the following simulation results are NOT available:
- 10-team league schedule and standings.
- 12-team or 16-team group-stage simulation.
- 9-team uneven group simulation.
- Qualification and knockout progression.
- Promotion/playoff/relegation.
- Re-run idempotency and historical-season preservation.
- Role-based organiser and Main Admin workflows.

## 5. Required simulation architecture

Use a disposable database created from a reviewed schema snapshot or an isolated Supabase branch. Do not connect it to production users or production secrets. Seed only synthetic teams and players. Keep real restored senior history outside the simulation environment.

The simulation harness must:
1. Create a synthetic season, competition, age-category link, groups, approved entries and teams.
2. Generate fixtures with a deterministic schedule seed and stable external test identifiers.
3. Validate fixture count, pairing uniqueness, no self-fixtures, group and category boundaries, and home/away distribution.
4. Apply synthetic results through the same approved result-writing path used by the app.
5. Recompute standings from published full-time results.
6. Evaluate qualification and bracket progression from the configured rules.
7. Re-run generation and calculation to prove idempotency.
8. Verify public and organiser views using anonymous, Club Manager, League Organiser, RTL Staff and Main Admin roles.
9. Preserve all unrelated historical rows.
10. Capture SQL assertions, UI evidence, errors and rollback evidence.

## 6. Mandatory test matrix

A. League scheduling:
- 10 teams single round-robin: 45 fixtures.
- 10 teams double round-robin: 90 fixtures.
- Every unordered pair appears once per leg, with reversed home/away in the second leg.
- No duplicate fixture in the same round or self-fixture.

B. Group stage:
- 12 teams in 3 groups of 4: 6 single-leg fixtures per group.
- 9 teams in 3 uneven groups: allocation and qualification follow the configured policy.
- 16 groups: Group A through Group P, with independent standings.
- No fixture crosses group or age-category boundaries during group play.

C. Standings:
- Played, won, drawn, lost, goals for, goals against, goal difference and points reconcile with source fixtures.
- Points-for-win configuration is honoured.
- Tie-break policy is deterministic and documented.
- Unpublished fixtures do not affect public standings.
- Unpublished competitions expose no public table.

D. Qualification and knockout:
- Top-position qualifiers resolve separately in each group.
- Best third-place selection uses a defined comparable rule.
- No team qualifies twice.
- Bracket slots reference the correct source fixture and winner.
- A draw after extra time uses the recorded shootout winner.
- Finalization rejects incomplete or inconsistent brackets.

E. PPR:
- Promotion, playoff and relegation flags work independently.
- Place counts are bounded by eligible teams.
- Ties resolve using configured rules.
- Playoff fixtures and outcomes reconcile with final standings.

F. Security and operations:
- Club Managers cannot alter other organisations' teams or fixtures.
- League Organisers remain within their owned competitions.
- Officials update only assigned fixtures and permitted match fields.
- Main Admin has intended global competition controls.
- Public users see published fixtures and results only.
- Repeated actions do not create duplicate fixtures or results.

## 7. Prioritised implementation order

1. Resolve source/database standings disconnect and group-aware standings.
2. Define the official tie-break policy and align database and UI calculations.
3. Implement idempotent fixture generation with group and age-category scoping.
4. Implement qualification and bracket progression.
5. Connect PPR settings to actual calculations and organiser UI.
6. Integrate competition result records and finalization.
7. Add automated assertions and run the full simulation in isolated QA.
8. Complete role-based UI testing and mobile verification.
9. Prepare a reviewed migration and rollback package. Do not apply to production until separately approved.

## 8. Batch 27 outcome

Completed:
- Traced release source competition loading and public fixture refresh.
- Confirmed standings renderer currently calculates from browser-local data.
- Confirmed no inspected source integration with competition results or PPR settings.
- Rechecked database function inventory and relevant RLS policies.
- Defined simulation isolation requirements and end-to-end test matrix.
- Recorded a prioritised implementation order.

Pending:
- Isolated disposable QA database.
- Fixture generation implementation.
- Group-aware database standings and app integration.
- Qualification and knockout progression implementation.
- PPR calculation implementation.
- Full tournament simulation and evidence.
- Role-based and mobile regression tests.

Not performed:
- No database writes or migrations.
- No source code changes.
- No tournament simulation.
- No production deployment.

Launch status: NOT READY for tournament operations certification. The source/database disconnect and missing qualification implementation are blocking functional gaps. Security and age-eligibility findings from Batches 23 and 24 also remain launch gates.
