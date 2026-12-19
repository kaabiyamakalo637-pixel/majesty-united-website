# RTL QA Batch 81: URR STAFFS RLS Review and Read-Scope Correction

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19
Status: STATIC REVIEW COMPLETE. DATABASE VALIDATION PENDING.

## Review completed
Re-inspected current staging function definitions and senior-table RLS state without changing the database.

Verified:
- rtl_is_staff(allowed_roles) is SECURITY DEFINER, owned by postgres, fixed search_path public, pg_temp, and checks active public.rtl_staff rows against auth.uid().
- rtl_is_competition_manager() is SECURITY DEFINER, owned by postgres, and delegates to rtl_is_staff with main_admin and rtl_staff.
- Senior data tables have RLS enabled.
- Existing global helper functions have EXECUTE for authenticated, not anon/public.
- URR Third Division still has owner_organization_id NULL and remains unpublished.

## Correction made to Batch 80 draft
The first draft allowed global administrators to manage group/assignment rows, but did not allow an assigned URR STAFFS user to read their own assignment and group metadata. This would block the planned current-auth UI from discovering its scoped workspace.

Added two read-only policies:
- rtl_senior_management_assignments_self_read: active user can read their own active assignment only.
- rtl_senior_management_groups_assigned_read: active assigned user can read metadata for their assigned active group only.

No user receives insert/update/delete rights over assignments or groups. Those remain global Main Admin / RTL Staff operations.

Updated migration:
- rtl/qa/migrations/20261219_urr_staffs_scoped_authorization_draft.sql
- Update commit: f8c1669b197e9bbac7e0e918499af395aec961cc

## Policy reasoning
- The scope predicate is SECURITY DEFINER and checks auth.uid() plus active group and assignment rows.
- The group metadata read policy checks the user's own assignment. The assignment self-read policy does not query groups, avoiding a policy cycle.
- Player policies resolve the player's club, then apply the club competition scope.
- Event and appearance policies resolve the fixture, then apply fixture competition scope.
- URR STAFFS is not added to the existing global staff role enum.
- Existing Main Admin / RTL Staff policies remain intact.
- Existing assigned official policies remain intact.

## Remaining validation
Not yet proven:
- Full PostgreSQL parser/DDL execution.
- Actual JWT role simulation.
- RLS interaction under real test identities.
- SECURITY DEFINER security review/advisors.
- Query plan and index performance.
- Current-auth browser integration.

The migration remains review-only. No schema or data writes were run against staging. No production changes or deployment.

## Next batch
Prepare a role matrix and static source integration adapter. Do not wire UI queries to the new tables until the migration is validated in an isolated database.
