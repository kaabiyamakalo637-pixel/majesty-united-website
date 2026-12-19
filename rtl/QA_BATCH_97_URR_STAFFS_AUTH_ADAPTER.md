# RTL Batch 97: URR STAFFS Authentication Adapter

Date: 2026-12-19
Branch: `qa/rtl-tournament-simulation-2026-12-19`

## Implemented

Updated `rtl/index.html` so URR STAFFS is resolved independently from ordinary `rtl_staff_assignments`.

- Added client-side role label `urr_staffs_manager`. No database enum was changed.
- Reads active rows from `rtl_senior_management_assignments` independently of ordinary RTL staff assignments.
- Resolves active groups and validates the exact group label `URR STAFFS`.
- Resolves and preserves the linked competition ID and name.
- Includes competition scope in the staff workspace picker label.
- Stores group and competition scope when a workspace assignment is activated.
- Clears senior scope when access is denied or the user signs out.
- Treats a missing optional senior assignment table as an absent optional feature, preserving ordinary staff access.
- Fails closed on other senior assignment, group or competition lookup errors.
- Includes URR STAFFS in restricted-role handling, preventing it from inheriting central Main Admin panels.

## Source verification

Re-fetched the committed application source and checked the adapter anchors. Results:

- PASS: roleLabel
- PASS: restrictedRole
- PASS: independentAssignmentQuery
- PASS: activeGroupValidation
- PASS: competitionBinding
- PASS: missingOptionalTableHandling
- PASS: failClosedOnOtherErrors
- PASS: scopeStoredOnActivation
- PASS: scopeClearedOnDeniedAccess
- PASS: competitionShownInPicker
- PENDING: dedicatedSeniorWorkspace

Source SHA: `b0e0f81db6e268bf636348234091912b7a52dcd0`
Bytes: 658088
Lines: 8073

## Important remaining gap

The current application source has no dedicated senior management dashboard or senior match workspace. This batch adds the access-resolution adapter only. It does not provide a usable URR STAFFS management interface yet.

The database assignment tables are still draft-only and do not exist in staging. No URR STAFFS group or user assignment has been created.

## Test status

- Source anchor checks: completed.
- Browser authentication test: not run.
- JWT/RLS authorization test: not run.
- PostgreSQL parser/runtime test: blocked by the missing disposable PostgreSQL 17 baseline.
- Senior workspace UI: pending.
- Staging and production: unchanged.
- No migrations executed and no paid Supabase branch created.

## Next batch

Build the dedicated competition-scoped senior management workspace, including safe empty states when the senior schema is not installed. Then validate its UI and role isolation before any database migration is proposed.
