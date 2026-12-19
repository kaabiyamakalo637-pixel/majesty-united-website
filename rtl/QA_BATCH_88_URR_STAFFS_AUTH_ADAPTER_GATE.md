# RTL Batch 88: URR STAFFS Authentication Adapter Gate

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19

## Result

Status: IMPLEMENTATION BLOCKED AT SAFE INTEGRATION BOUNDARY.

The current authentication adapter was inspected in `rtl/index.html`.

## Verified current behaviour

- `getStaffAccess(userId)` queries active rows from `public.rtl_staff_assignments`.
- It rejects users with no ordinary staff assignment before any URR STAFFS lookup.
- `activateStaffWorkspace()` routes only the five existing roles.
- `updateAdminAccess()` hides central admin children only for the current restricted-role list.
- `setStaffWorkspaces()` supports multiple existing staff assignments.
- Sign-out clears the four existing staff state variables.
- Login and session bootstrap both depend on `getStaffAccess()`.

## Adapter requirements

A safe adapter must:
1. Query ordinary staff assignments first.
2. Query URR STAFFS assignments independently, including for users with no ordinary staff assignment.
3. Distinguish a missing migration/table from permission, network or schema errors. Existing roles must remain usable if the optional module is absent. Other lookup errors must fail closed.
4. Resolve only active group metadata and preserve group_id and competition_id per workspace.
5. Represent the new workspace as a client-side role, not a new `rtl_staff_role` enum value.
6. Add `urr_staffs_manager` to restricted roles.
7. Route it to a dedicated senior workspace and never load central youth administration functions.
8. Clear senior group and competition scope on sign-out and session reset.
9. Support multiple senior competition assignments without collapsing scopes.
10. Keep Main Admin and RTL Staff priority and access unchanged.

## Critical dependency

The reviewed migration creates the group and assignment tables and self-read RLS policies, but it has not been applied or parsed by PostgreSQL. The current staging database has no verified URR STAFFS group or user assignment. Therefore the adapter cannot be end-to-end tested against a real assigned account.

## Batch decision

No application source change was committed in this batch. Adding an untested authentication path before the underlying table/RLS contract is installed would risk locking out existing users or granting an incorrect workspace.

No staging or production database changes were made. No deployment occurred.

## Required before app adapter implementation

- PostgreSQL parse and execution review of the migration on an approved isolated database.
- Confirm the exact URR Third Division competition and group seed.
- Main Admin assigns named users to the group.
- Verify self-read RLS for assignment and group metadata with authenticated JWT tests.
- Then implement and test the adapter, workspace picker, dedicated dashboard and logout clearing as one coordinated app change.

## QA classification

- Source inspection: COMPLETED.
- Existing role flow mapping: COMPLETED.
- Adapter implementation: BLOCKED pending database contract validation.
- PostgreSQL migration execution: NOT TESTED.
- JWT/RLS tests: NOT TESTED.
- Browser/mobile tests: NOT TESTED.
- Staging changes: NONE.
- Production deployment: NOT APPROVED.
