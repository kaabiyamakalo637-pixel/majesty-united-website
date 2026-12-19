# RTL Batch 25: Competition and Tournament Data-Integrity Audit

Status: read-only audit complete. No data or schema changes.
QA branch: qa/rtl-tournament-simulation-2026-12-19
Staging database: rmftoabjghnhqmueyvos
Release baseline: cb0ac5bd3b3edc30ad81129eb10879a51c3c8986

## 1. Current staging data snapshot

Current row counts:
- Seasons: 2
- Competitions: 5
- Competition age-category links: 5
- Competition groups: 18
- Competition entries: 6
- Teams: 5
- Fixtures: 2
- Competition result records: 0

The two fixtures currently consist of one scheduled and one full_time record. This is a structural audit, not a complete tournament simulation. The live staging data is too small to prove group-stage, league table, knockout qualification or full competition completion.

Competition inventory:
- U19 Championship: unpublished, one age-category link, no teams or fixtures.
- URR Third Division: unpublished, one age-category link, two teams, one fixture.
- U17 Championship: unpublished, one age-category link, no teams or fixtures.
- RTL TEST COMPETITION: published, two age-category links, three teams, one fixture.
- RTL TEST COMPETITION. (trailing full stop): published, no age-category links, no teams or fixtures.

The duplicate-looking competition names are separate records. Do not merge or delete them without checking ownership, entries, history and references.

## 2. Schema constraints confirmed

- Competition age-category links are unique by competition and age category.
- Competition format is limited to league, group_stage, knockout and group_stage_knockout.
- Group count is 2 to 16 for group-stage formats.
- Groups have unique number and label within an age-category link, with group numbers 1 to 16.
- Teams are unique by competition and display name.
- Fixtures reject identical home and away teams and have nonnegative scores and clock elapsed seconds.
- Fixture match_period is constrained to known match phases.
- Competition results are unique per competition and include distinct placement checks and nonnegative scores.
- Foreign keys protect competition, team and fixture references from deletion.

## 3. Group allocation logic

The release organiser UI uses the three-argument RPC rtl_assign_team_to_competition_group(team, competition_age_category, group). This is the correct path because it explicitly identifies the age-category link.

The current database also retains a two-argument overload rtl_assign_team_to_competition_group(team, group). That legacy overload:
- Selects the first age-category link for the team's competition without ordering.
- Does not verify that the chosen age category is a group-stage format.
- Uses a hard-coded maximum of five active teams per group.
- Checks group membership against that first age-category link.
This overload is unsafe for competitions with multiple age categories. It is Main Admin-only, but remains a database compatibility risk. Review and retire it only after checking all client call sites and dependent workflows.

The three-argument overload:
- Verifies the supplied age-category link belongs to the team's competition and is active.
- Verifies organiser ownership or Main Admin role.
- Requires an approved competition entry.
- Requires group-stage format and active group within configured group_count.
- Uses a hard-coded maximum of five active teams per group.
- Updates team category and group assignment.

The five-team capacity is not a universal competition rule and should not be hard-coded if RTL supports different tournament sizes. Confirm desired group capacity or make it a competition setting before changing it.

The group configuration RPC creates missing group rows and toggles is_active based on group_count. It does not remove group rows. This is good for preserving IDs, but reducing group_count must be tested with existing team assignments. Current audit found no active team assigned to an inactive group.

The observed group summary query initially multiplied active group counts through joins to teams. Counts must use count(distinct group.id). Corrected interpretation: the test category configured for four groups has four active groups, not eight. No defect is inferred from the uncorrected aggregate.

## 4. Fixture integrity

The rtl_validate_youth_fixture_teams trigger confirms both teams belong to the fixture competition and that any assigned official is an active match official.

It does not verify that both teams belong to the same competition_age_category_id. Current data query found no fixture with mismatched team age-category links. This is an unguarded integrity edge case, not a currently observed bad record.

Required safeguard:
- For youth fixtures, both teams must have a non-null matching competition_age_category_id.
- Both teams must be active and have approved competition entries.
- If the competition is group-stage, fixture generation should ensure teams are from the intended group where the round is a group-stage round.
- For knockout rounds, validate participants against the relevant qualification results.

No fixture-generation RPC was found in the reviewed function inventory. Do not assume round-robin or knockout schedule generation is database-backed. The app scheduling path needs a separate full audit and runtime simulation.

## 5. Competition finalization

rtl_finalize_competition is Main Admin-only and checks:
- Two semi-final fixtures and a final exist.
- Semi-finals have decisive full_time results.
- Final has a decisive full_time result.
- Final participants match the semi-final winners.
- Optional third-place fixture has a decisive result and participants match the semi-final losers.
- Writes or updates one competition result row.

Risks and missing validations:
- Fixture lookup selects the latest fixture by exact lower-case round_label text. Labels must match exact expected strings.
- It does not verify all referenced fixtures are published or that all teams are active/approved.
- It does not check that semi-finals, final and third-place fixture belong to the same competition age category when a competition has multiple categories.
- It does not validate a penalty shootout result or a separate winner when the full-time score is tied. The current finalization path rejects tied scores.
- It does not establish league or group-stage champions. It only handles semi-final/final tournament format.
- A third-place fixture is optional, which is consistent with competitions without a bronze match.

Do not call finalization in live data during this audit. It would write a result record. A transactional test is required in an isolated database.

## 6. Current observed data anomalies and caveats

- Two competitions have similar names, one with a trailing full stop. Confirm whether one is a test duplicate before launch.
- The staging data has only two fixtures and no competition result rows. It does not provide evidence of complete tournament operation.
- Current fixture data has no age-category mismatch.
- Current active team assignments do not point to inactive groups.
- No current result row points to a final fixture from another competition.
- No active group over-capacity was confirmed from the available five teams. The five-team capacity itself remains a design limitation.

## 7. Required simulation test matrix

Use isolated disposable QA data only:
1. League: 10 teams, full round-robin schedule, each pair exactly once, no self-fixtures.
2. Group stage: 12 teams in 3 groups of 4, validate all group fixtures and standings.
3. Group stage: 16 teams in 4 groups of 4, validate balanced allocation and no cross-group fixture.
4. Group stage: 9 teams across 3 groups, validate uneven group size and qualification rule.
5. Group stage: 16 groups, validate group labels A to P and no overflow.
6. Group reconfiguration: reduce group count with teams assigned to higher groups, ensure no silent orphaning.
7. Multi-age competition: assign U17 and U19 teams to separate groups and reject cross-category fixtures.
8. Knockout: generate quarter-finals/semi-finals/final and verify each participant advances from the correct previous result.
9. Finalization: reject incomplete/tied finals and mismatched semi-final winners.
10. Penalty shootout: ensure a tied match with shootout winner is representable and finalization uses the shootout winner.
11. Repeat finalization: confirm idempotent update of the competition result and audit trail.
12. Historical preservation: editing current competition settings does not alter previous-season fixtures or results.

## 8. Batch 25 result

Completed:
- Audited competition, season, age-category, group, entry, team, fixture and result structures.
- Reviewed group configuration and both team-group assignment RPC overloads.
- Reviewed fixture validation trigger.
- Reviewed competition finalization RPC.
- Checked current data for category mismatch fixtures, inactive group assignments and result fixture mismatch.
- Recorded current data limitations and simulation requirements.

Not performed:
- No data changes.
- No SQL changes.
- No source changes.
- No fixture generation.
- No finalization RPC execution.
- No runtime tournament simulation.
- No deployment.

Priority defects/risks:
1. Retire or harden the two-argument group assignment overload after dependency review.
2. Add same-age-category fixture validation.
3. Replace hard-coded five-team group capacity with a defined competition rule.
4. Review finalization for multi-age categories and penalty shootouts.
5. Run complete league/group/knockout simulation against isolated QA data.

Launch readiness: not established. The current data sample is insufficient to certify tournament operations.
