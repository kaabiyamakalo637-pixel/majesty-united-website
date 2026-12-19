# RTL Batch 39: Senior Privacy and Role-Grant Remediation

Status: SQL draft committed. Not executed.

## Public privacy changes
- Public team-sheet player visibility now requires approved player status, public profile approval and recorded guardian consent.
- Public substitution visibility requires consent and approval for both outgoing and incoming players.
- Public shootout visibility requires consent and approval for the kicker.
- Existing publication, fixture status and team-sheet publication conditions remain.

## Function grants
The draft revokes direct anon/authenticated EXECUTE on identified trigger helper functions. Trigger bindings are expected to invoke trigger functions through their trigger context, but this must be confirmed in disposable QA. No changes are proposed to rtl_team_is_public or rtl_app.current_user_role pending callsite review.

## Verification status
- Source-level review of Batch 32 privacy policies and Batch 24 security audit.
- SQL file committed and fetched for verification.
- No SQL compilation or database role tests.
- No Supabase changes.
- No app changes or deployment.

## Launch gates
1. Confirm function signatures and trigger dependencies in the target QA catalog.
2. Test all public consent combinations under anon.
3. Test club manager, league organiser, match official, RTL Staff and Main Admin.
4. Confirm public live match pages still show consented players, substitutions and shootout events.
5. Re-run Supabase security linter and inspect all SECURITY DEFINER views.
6. Decide whether each public SECURITY DEFINER view remains justified or is converted to SECURITY INVOKER with equivalent underlying RLS.
