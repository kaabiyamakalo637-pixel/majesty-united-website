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
