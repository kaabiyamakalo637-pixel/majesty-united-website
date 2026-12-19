# RTL Batch 47: Configurable Knockout Qualification

Status: Configuration schema draft committed. No database changes executed.

## Live schema findings
- Competition age categories store competition format and group count.
- Groups store group number, label and active state.
- Teams store age-category link and group_name.
- Competition stores points_for_win.
- No existing qualification-rule table or adopted qualifiers-per-group / best-third-place policy was found.
- Current organiser standings code calculates points, goal difference and goals scored, then uses team name as its final tie-break. It does not implement configurable head-to-head or fair-play ordering.

## Draft
Adds a proposed `rtl_knockout_qualification_rules` table with:
- qualifiers per group;
- number of best third-place qualifiers;
- configurable tie-break order;
- optional third-place match requirement;
- active state.

Adds a read-only validation function that checks group/team counts and reports whether the configured number of qualifiers maps to a 4, 8 or 16-team bracket.

The migration ends in ROLLBACK. It does not create fixtures, assign qualified teams or change existing data.

## Important limitation
The rule table is not yet integrated into the organiser UI or standings engine. Automatic fixture generation is deliberately blocked until the competition owner selects a valid qualification model and the bracket mapping for the resulting 4, 8 or 16 teams. This avoids silently imposing a qualification format.

## QA
- Live schema inspected read-only.
- No qualification settings currently found.
- SQL draft source checks pending.
- No PostgreSQL execution, browser test or production deployment.
