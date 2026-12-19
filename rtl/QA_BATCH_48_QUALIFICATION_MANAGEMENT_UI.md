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
