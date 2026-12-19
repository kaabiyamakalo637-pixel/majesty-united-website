# RTL QA Batch 83: URR STAFFS Database Boundary Hardening

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19

## Changes made
Updated the review-only migration:
rtl/qa/migrations/20261219_urr_staffs_scoped_authorization_draft.sql

1. Moved the SECURITY DEFINER authorization helper from exposed public schema into rtl_private.
2. Set an empty search_path and fully qualified referenced objects.
3. Revoked PUBLIC and anon execution. Authenticated receives schema USAGE and function EXECUTE only.
4. Added a private trigger guard so a URR STAFFS group can reference only a competition whose category type is senior and whose competition_kind is league.
5. Restricted group_name to the fixed URR STAFFS label, avoiding accidental scope changes caused by renaming.
6. Kept the existing competition-scoped RLS predicates and separate assignment model.

Commits:
- Private helper: 2f9acb1ad9311bcf619b995b36138071c8dcfb9d
- Senior competition guard: 5ec9d26da824eb90362dfaf5e3a3d3efed071398

## Read-only evidence gathered
Current URR Third Division record:
- ID: afa57f1a-c536-4d0b-8346-81ab35ba94d4
- competition_kind: league
- linked category: URR Third Division
- category competition_type: senior
- owner_organization_id remains NULL.

Current staging schema inventory confirms rtl_private does not yet exist. No schema was created there. Existing staging data and policies remain unchanged.

## Static checks
Migration source was re-fetched after updates. Static text checks confirm:
- helper reference uses rtl_private
- no old public helper reference remains
- empty search_path is specified
- auth.uid() is checked
- senior competition guard is present
- fixed URR STAFFS group label constraint is present
- function dollar delimiters are balanced

These checks do not prove PostgreSQL parser success, RLS correctness, trigger runtime, or JWT behaviour.

## Status
- Migration source hardening: complete.
- Static source checks: passed.
- PostgreSQL parser/execution: pending.
- Trigger and RLS runtime: pending.
- Isolated JWT tests: pending.
- Current app integration: pending.
- Live staging and production: unchanged.

## Next
Continue reviewing table privileges, trigger execution semantics, cross-table RLS paths and competition scoping. Do not apply this draft to live staging.
