# RTL QA Batch 87: RLS Composition and Security Boundary Review

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19

## Completed

- Re-read the Supabase skill and current Row Level Security documentation.
- Inspected existing senior-table RLS policies.
- Checked existing senior public view ownership and options.
- Ran the current Supabase security advisor.
- Added a focused RLS policy-composition regression matrix.

## RLS findings

All inspected senior table policies are PERMISSIVE. PostgreSQL combines matching permissive policies with OR.

Existing paths:
- Main Admin / RTL Staff use global competition-manager policies.
- Assigned match officials use fixture-bound policies for reads, fixture updates, event inserts and appearances.
- Public fixture reads require a published competition and an allowed fixture status.
- Public event reads require a published competition and live, half-time or completed status.
- Public club applications are restricted to pending status with reviewer and creator fields unset.
- Senior player SELECT is restricted to the existing manager and assigned-official paths. No direct anonymous SELECT policy exists.

The proposed URR STAFFS policies add a competition-specific path. They do not replace or narrow existing paths. The role regression tests must prove that this additional OR path does not grant Club Managers or League Organisers senior-wide access.

## View security finding

The three inspected public senior views are owned by postgres and have security_barrier=true. They do not show security_invoker=true in reloptions. They therefore retain view-owner access semantics.

Do not switch them to security_invoker as part of this work without checking underlying table grants, RLS policies and public page queries. A blind conversion could break public standings, club listings or statistics.

## Supabase advisor

The current security advisor reports 34 existing SECURITY DEFINER function exposure warnings and one leaked-password-protection warning. Examples include existing public helper functions. These are existing project findings, not introduced by the un-applied URR STAFFS draft.

The URR STAFFS authorization helper is drafted in the unexposed rtl_private schema with a fixed empty search_path and auth.uid() membership check. The draft has not been applied, so the advisor has not validated it in the database.

Do not bulk-revoke existing functions in this batch. That could break current app RPCs and policies. Each existing function requires an individual caller and privilege review.

## New QA file

- rtl/qa/rtl_senior_rls_policy_composition_review.sql
- Commit: 187022e3eb91d16726cac24b93c263cc94062583

## Status

- Existing senior RLS policy inventory: INSPECTED.
- Permissive policy composition: CONFIRMED.
- Existing public senior view options: INSPECTED.
- Supabase security advisor: RUN.
- Policy composition regression matrix: COMMITTED, not executed.
- PostgreSQL migration parser: NOT TESTED.
- JWT role simulations: NOT TESTED.
- Migration application: NOT DONE.
- Current-auth senior UI adapter: NOT IMPLEMENTED.
- Production deployment: NOT APPROVED.

## Next batch

Prepare a minimal current-auth senior workspace adapter without restoring the incompatible legacy data layer. Keep it inactive until the URR STAFFS migration and its RLS tests pass in an isolated PostgreSQL environment.
