# RTL Batch 45: Fixture Generation and Group Integrity

Status: QA implementation committed. Database guard is a review draft only.

## Implemented in QA branch
- Organiser fixture creation and editing checks that both selected teams belong to the chosen competition.
- For group-stage age categories, both teams must share the same age-category link and the same non-empty group.
- Organiser fixture form checks for an existing pairing in the same normalized round, in either home/away direction. Cancelled and postponed fixtures are excluded.
- Main Admin group assignment now calls the three-argument `rtl_assign_team_to_competition_group` overload and supplies the team's explicit competition age-category link. The older two-argument overload is no longer called by this UI path.

## Live staging findings
- The database contains two overloads of `rtl_assign_team_to_competition_group`.
- The newer three-argument overload checks active age-category ownership, approved entry, group ownership and group capacity.
- The older two-argument overload selects an age-category link with `limit 1`, has narrower role authorization and checks group capacity across a different scope. It should be retired only after all callers and grants are confirmed.
- `rtl_validate_youth_fixture_teams()` exists in the catalog, but the trigger inventory query returned no attached trigger for this function. The current fixture table has foreign keys and a no-self-fixture check, but no database guard for same competition age category or same group.
- `rtl_finalize_competition()` identifies semi-finals/final by exact round labels and decides winners using home_score/away_score only. It does not read penalty shootout winner data. A knockout final decided by penalties therefore needs a separate verified shootout-winner field or an agreed finalization interface.
- No unique fixture-pair constraint was found. Same-pair double legs require an explicit round/leg identity rule before a database unique index is safe.

## QA SQL draft
`rtl/qa/migrations/20261219_fixture_group_integrity_guard_draft.sql` adds a proposed BEFORE INSERT/UPDATE trigger to enforce:
- both teams exist, are active and belong to the fixture competition
- both teams share an age-category link
- group-stage fixtures pair teams from the same active group

It runs in a transaction and ends with ROLLBACK. It has not been executed. Do not apply it to either Supabase project.

## Tests
- Source-level verification of the QA UI checks: pending after commit.
- Database trigger execution: not run.
- Real organiser and Main Admin browser tests: not run.
- Duplicate-pair database uniqueness: not implemented pending round/leg identity decision.
- Shootout-aware competition finalization: pending.

## Safety
No Supabase data or schema changed. No production deployment. The release candidate was not modified.
