# RTL Batch 26: Standings, Qualification and Fixture Progression Audit

Status: source/database inspection complete. No code or database changes.
Branch: qa/rtl-tournament-simulation-2026-12-19
Release source: release/rtl-stable-2026-12-16
Staging database: rmftoabjghnhqmueyvos

## 1. Standings view findings

The staging database has public.rtl_youth_standings. It:
- Counts only fixtures with status full_time and published_at set.
- Adds home and away match rows.
- Calculates played, wins, draws, losses, goals for/against, goal difference and points.
- Awards a fixed 3 points for a win and 1 for a draw.
- Returns rows for active teams whose organisation and competition entry are approved and whose competition is published.

Critical gap: the view groups only by competition_id and team_id. It does not group by competition_age_category_id or group assignment. It therefore produces one competition-wide table, not separate Group A, Group B and Group C standings. This does not satisfy group-stage standings when multiple groups exist in one competition.

The competition table has points_for_win, but rtl_youth_standings hardcodes 3 points and does not read the competition setting. Configurable points are therefore not honoured by this view.

No database function for qualification, promotion or relegation was found by the targeted function-name scan.

## 2. PPR configuration

public.rtl_competition_ppr_settings exists and stores:
- enabled flag
- promotion places
- playoff places and format
- relegation places
- tie resolution
- playoff outcome
- qualifier places
- qualifying_positions array
- playoff start date and schedule
- playoff_enabled and relegation_enabled

No PPR rows currently exist in staging. No corresponding qualification calculation function was found in the database function-name scan. Presence of configuration fields does not prove qualification is calculated or displayed.

## 3. Release app source findings

The release source contains a public refresh path that reads public.rtl_teams and public.rtl_fixtures, then maps those records into a browser-local fixture model. It does not query rtl_youth_standings or rtl_competition_results in the inspected public refresh path.

The release source contains standings page UI and local seed/store helpers. The inspected sections use local data structures for the standings page. A complete call-site trace is still required to prove whether another source populates that store. Do not treat the current public standings UI as verified database-backed standings.

The release source has no references to rtl_competition_results or rtl_competition_ppr_settings. It has no explicit qualification function reference. The final result and PPR schema therefore appear disconnected from the inspected release app.

The release source has no fixture-generation RPC reference for round-robin or group-stage schedule creation in the inspected search. Batch 25 also found no fixture-generation RPC in the relevant public database function inventory.

## 4. Fixture and result data checks

Read-only checks found:
- No duplicate unordered team pair within a competition in current fixture rows.
- No team whose competition_age_category_id points to a category link belonging to a different competition.
- No current fixture whose home and away teams have different age-category links.
- No current result row whose final fixture belongs to another competition.
- Current staging has only two fixtures and zero competition result rows.

These are clean results for the tiny current sample. They do not prove duplicate prevention or qualification integrity under tournament-scale data.

## 5. Required functional corrections

1. Add group-aware standings. Group by competition, age-category link and group. Exclude unassigned teams from group tables or surface them as an explicit setup error.
2. Read points_for_win from the competition record, or enforce a fixed three-point rule and remove misleading configurability.
3. Define and implement tie-break order. At minimum document points, goal difference, goals scored and head-to-head treatment. Do not assume the current view's row order is a valid ranking.
4. Implement qualification calculations from configured qualifying_positions and group standings. Validate each group's position separately and avoid duplicate qualification slots.
5. Implement promotion, playoff and relegation outcomes from PPR settings. The current settings table alone is not functional logic.
6. Implement fixture generation for league and group formats with idempotency, correct round labels, no self-fixtures, no duplicate pairings, and competition/category/group scope.
7. Connect public standings and results pages to database-backed views/tables. Remove dependence on local-only standings data for official competition records.
8. Connect competition finalization to a reliable tournament bracket and the correct age-category link. Include shootout winner handling where applicable.

## 6. Required isolated simulation cases

- 10-team double round-robin: 90 fixtures, every pair twice, home/away reversed, no self-fixtures.
- 10-team single round-robin: 45 fixtures, every pair once.
- 12 teams, 3 groups of 4: each group has 6 fixtures for single round-robin and its own standings.
- 9 teams, 3 groups: verify uneven group sizes and qualification rules.
- 16 groups: verify all groups A to P are represented and independently ranked.
- Configurable win points: test values 2 and 3 and verify standings respond consistently.
- Equal points: verify tie-break sequence with head-to-head and goal difference test data.
- Qualification: top two in each group, plus best third-place teams, verify deterministic selection and no duplicate team.
- PPR: promotion, playoff, relegation enabled and disabled combinations.
- Knockout: verify winners advance only from their linked fixture and no team enters two conflicting next-round slots.
- Re-run schedule generation: no duplicates or overwritten match results.
- Unpublished competition: no public standings or results leakage.
- Multi-age competition: U17 and U19 group standings and qualification remain separate.

## 7. Batch 26 outcome

Completed:
- Inspected public youth standings view definition.
- Inspected PPR configuration schema and current rows.
- Searched database functions for standings, qualification, promotion and relegation.
- Inspected release app references to standings, qualification, PPR, fixtures and competition results.
- Ran read-only duplicate fixture, team/category and result/fixture consistency checks.
- Documented required simulation matrix.

Not performed:
- No database writes or migrations.
- No source edits.
- No fixture generation.
- No qualification calculation.
- No standings simulation.
- No deployment.

Launch status: not ready for tournament certification. Group-aware standings and qualification are unverified and have identified implementation gaps.
