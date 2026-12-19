-- RTL Batch 85: policy composition and scope test additions.
-- Review-only expectations. Must run in an isolated database with disposable identities.

-- Existing policies are permissive by default. For a given command, matching policies
-- combine with OR, not AND. Confirm intended outcomes:
-- 1. Main Admin / RTL Staff retain global management via existing manager policies.
-- 2. URR STAFFS assignment grants management only where rtl_private.is_urr_staff_for_competition
--    returns true for the row's competition.
-- 3. Assigned official read/update/insert policies remain independent and fixture-bound.
-- 4. Public club application insert remains limited to pending rows with no reviewer/creator.
-- 5. Public fixture/event read remains publication/status constrained.
-- 6. Club Manager role gains no senior-wide write access from these additions.
-- 7. League Organiser role gains no senior-wide write access from these additions.

-- Cross-scope deny tests:
-- U1 assigned only to C1 cannot SELECT/UPDATE/DELETE C2 senior clubs.
-- U1 assigned only to C1 cannot SELECT/UPDATE/DELETE C2 senior players.
-- U1 assigned only to C1 cannot SELECT/UPDATE/DELETE C2 fixtures/events/appearances.
-- U1 cannot INSERT a C2 row or reassign a C1 row to C2.
-- U1 cannot create or change group/assignment membership.
-- U1 loses all scoped access after assignment or group deactivation.

-- Existing role regression tests:
-- Main Admin can still manage both C1 and C2.
-- RTL Staff can still manage both C1 and C2.
-- Club Manager cannot gain global senior write access.
-- League Organiser cannot gain global senior write access.
-- Assigned official can only operate on fixtures assigned to that official.
-- An unassigned official cannot access senior fixture operations.
-- anon retains only existing public read and pending application insert behaviour.

-- Important: do not interpret policy names or UI role labels as proof of RLS.
-- Validate with real authenticated JWT identities and assert returned row counts.
