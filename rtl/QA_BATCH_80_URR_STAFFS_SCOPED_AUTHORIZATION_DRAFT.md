# RTL QA Batch 80: URR STAFFS Scoped Authorization Draft

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19
Status: DRAFT CREATED. NOT APPLIED. NOT RUNTIME-TESTED.

## Work completed
Created review-only SQL draft:
- File: rtl/qa/migrations/20261219_urr_staffs_scoped_authorization_draft.sql
- Commit: 6391f919118e622f73a38163c886d10919f579ad

## Design
The draft introduces:
- rtl_senior_management_groups, one named management group per senior competition.
- rtl_senior_management_assignments, mapping authenticated staff users to a group.
- rtl_is_urr_staff_for_competition(uuid), a competition-scoped authorization predicate.
- RLS policies granting URR STAFFS scoped management access to senior clubs, senior players, fixtures, match events and player appearances.

The draft does not alter the existing rtl_staff_role enum. It does not grant global access. Main Admin and RTL Staff retain their existing global policies. Existing match official policies remain in place.

## Safety controls
- No URR STAFFS group row is seeded.
- No staff user is assigned.
- No organisation is created or linked by assumption.
- No competition owner is changed.
- No existing staging or production database is modified.
- No paid Supabase branch is created.

## Verified facts used
- Current URR Third Division competition ID: afa57f1a-c536-4d0b-8346-81ab35ba94d4.
- Current owner_organization_id is NULL.
- Existing organisation type constraint permits academy, senior_club and league_organiser only. No URR STAFFS organisation type exists.
- Existing rtl_staff_assignments uses the current staff role enum and cannot represent the new dedicated scoped group without changing the enum or creating a separate mapping.
- Existing global competition manager predicate covers Main Admin and RTL Staff.
- Senior data tables and columns were inspected in Batch 79.

## Review findings and limits
- The migration draft was authored from inspected schema and RLS definitions.
- It has not been run through PostgreSQL parser or applied to an isolated database.
- RLS interaction tests have not been run. In particular, policy subqueries across senior tables must be tested under actual JWT identities and Postgres RLS behaviour.
- The SECURITY DEFINER predicate must receive a dedicated review for ownership, function grants, search_path, and recursion behaviour before approval.
- Group and assignment admin UI is not implemented.
- Current login flow does not yet load scoped URR STAFFS assignments.
- Senior management UI is not restored or integrated.
- No browser, mobile, or role simulation has been run.

## Next batch
1. Review and harden the SQL draft, especially policy recursion and privilege boundaries.
2. Validate SQL in an isolated database before any staging use.
3. Add current Supabase Auth assignment loading and URR STAFFS workspace gating.
4. Restore the senior management workspace against current schema fields, not historical REST/session helpers.
5. Add the Main Admin assignment management UI.
6. Implement match lineups, clock, substitutions and shootout only after their backend contracts are validated.

## Release status
Combined RTL + senior module remains the target. No deployment approval. Batch 80 is not a completed feature release.
