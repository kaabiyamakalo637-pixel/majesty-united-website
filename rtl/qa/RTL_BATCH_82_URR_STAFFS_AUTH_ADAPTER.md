# RTL Batch 82: Current-auth URR STAFFS integration adapter

Status: DESIGN-ONLY. Not wired into rtl/index.html. The database migration is still review-only.

## Existing login contract
The current app authenticates through Supabase Auth and then calls getStaffAccess(userId), which currently requires at least one active row in public.rtl_staff_assignments. Workspace selection then calls activateStaffWorkspace(assignment). Restricted workspaces are hidden by updateAdminAccess().

A URR STAFFS user may exist only in rtl_senior_management_assignments. If the app continues to require a base rtl_staff_assignments row, such a user will be rejected before the senior workspace is discovered. This is a confirmed integration gap.

## Required adapter behaviour
1. Keep the existing rtl_staff_assignments query and validation unchanged for current roles.
2. Separately query rtl_senior_management_assignments for the authenticated user, filtered is_active=true, and join/read the corresponding active group metadata.
3. Treat a missing relation as migration-not-installed. Do not fail existing role login because of this optional feature lookup.
4. Treat any other lookup error as a fail-closed access-check error. Do not silently ignore permission or network errors.
5. Convert each valid group assignment into a workspace record:
   - role: urr_staffs_manager
   - organizationId: null
   - competitionId: group.competition_id
   - groupId: group.id
   - organizationName: URR STAFFS
6. Preserve the competitionId and groupId in the selected workspace state. Never trust a client-supplied competition ID for authorization. Every read/write must remain subject to database RLS.
7. Add role label URR STAFFS.
8. Add urr_staffs_manager to restrictedRole. This is mandatory. Otherwise the role inherits central admin panels.
9. Add a dedicated URR STAFFS dashboard panel. Show only the selected competition and its senior operations.
10. activateStaffWorkspace() must route urr_staffs_manager only to loadUrrStaffsDashboard(competitionId, groupId). It must not call Main Admin loaders.
11. The workspace picker must support multiple regular and URR STAFFS workspaces without losing the competition scope.
12. On sign-out, clear selected group and competition state.

## Access precedence
Do not merge URR STAFFS into rtl_staff_role. Do not assign it a generic rtl_staff or league_organiser role. Do not give it global central-admin access.

## Failure handling
- Migration absent: existing roles continue working. URR STAFFS-only account receives a clear unavailable message, not a false permission grant.
- Inactive group/assignment: no URR STAFFS workspace is offered.
- Cross-competition query: RLS must return no rows or reject the write.
- Any permission failure: display access unavailable and log technical details without exposing secrets.

## Integration acceptance criteria
- Existing Main Admin, RTL Staff, Club Manager, League Organiser and Match Official login behaviour remains unchanged.
- URR STAFFS-only user can authenticate and sees only the scoped workspace after migration is validated.
- User with both regular role and URR STAFFS sees separate selectable workspaces.
- No URR STAFFS user sees central admin panels.
- A modified browser request cannot read or write another competition.
- Sign-out and session refresh clear stale scope state.

## Verification boundary
This adapter is not executable production code. No browser/mobile tests were possible in this batch. Do not connect it to the live app until the RLS migration passes isolated PostgreSQL and JWT tests.
