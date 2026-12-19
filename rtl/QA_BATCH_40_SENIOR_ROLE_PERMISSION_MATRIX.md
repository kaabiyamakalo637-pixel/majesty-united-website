# RTL Batch 40: Senior Role-Permission Matrix and Security Probes

Status: test harness committed. Not executed.

## Role coverage
- Anonymous public visitor.
- Club Manager, own club and foreign club.
- League Organiser, own and foreign competition.
- Match Official, assigned and unassigned fixtures.
- RTL Staff.
- Main Admin.

## Resource coverage
Fixtures, team sheets, team-sheet players, match state, match events, substitutions, shootout and public views.

## Security view review
The harness inventories the seven previously flagged SECURITY DEFINER views, their invoker option, grants and SQL definition. It does not automatically convert them. Conversion requires confirming view dependencies, intended public columns, underlying RLS and release-app behaviour.

## Trigger grants
The harness inventories direct anon/authenticated EXECUTE grants and confirms whether each helper remains attached to a trigger. Trigger attachment does not prove no direct application call exists. App callsites must be checked before revocation is retained.

## Important test status
The role matrix is an expected-access specification. Its cases intentionally start as NOT RUN. The catalog probes can confirm RLS is enabled and policies exist, but only real JWT-role tests prove effective access.

## Execution safety
Transaction-local temporary tables only. The script ends with ROLLBACK. Run only in disposable QA after schema drafts are installed. No production or existing Supabase project changes.

## Launch gates
1. Create seeded QA identities for all six roles.
2. Execute each expected allow/deny case using actual JWT claims.
3. Verify all seven view definitions and public data minimisation.
4. Check trigger helper callsites and grants.
5. Re-run security linter.
6. Verify public pages and senior live match functions after security changes.
