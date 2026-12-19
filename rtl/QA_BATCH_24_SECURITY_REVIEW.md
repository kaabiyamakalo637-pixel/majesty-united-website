# RTL Batch 24: Staging Security Review

Status: read-only review complete. No remediation applied.
Target: newer staging project rmftoabjghnhqmueyvos
QA branch: qa/rtl-tournament-simulation-2026-12-19
Release baseline: cb0ac5bd3b3edc30ad81129eb10879a51c3c8986

## Executive summary

The Supabase security linter reports seven critical SECURITY DEFINER views. Six are in public and grant SELECT to anon and authenticated. Their SQL definitions contain explicit publication, approval, consent or status filters, but SECURITY DEFINER view execution bypasses the querying user's underlying table RLS. Treat these as a critical review item, not as proof of data exposure. The predicates must be validated against intended public data and tested under anon/authenticated roles.

The public SECURITY DEFINER functions executable by anon are mostly trigger functions. Direct execution of trigger functions outside trigger context is expected to fail, but this was not runtime-tested. Two other public functions expose a boolean or are trigger helpers and should be reviewed. The rtl_app.current_user_role() function returns the current authenticated user's active role and returns no role for anon because auth.uid() is null. rtl_app.generate_player_id() is a trigger function.

No security changes were made.

## 1. Seven SECURITY DEFINER views

### Public views with anon SELECT

1. public.rtl_public_player_profiles
   - Returns name, nationality, position, player photo, team and competition.
   - Filters approved player registration, public_profile_approved, guardian consent, approved organisation and competition entry, active team and published competition.
   - Risk: the view bypasses underlying RLS. Confirm photo path and personal fields are intended for public display and consent covers this disclosure.

2. public.rtl_public_senior_clubs
   - Returns approved club identity, location, home ground and crest for published competitions.
   - Explicit publication and approval filters exist.

3. public.rtl_senior_player_statistics
   - Returns senior player names, club, appearances, minutes, goals and assists.
   - Filters approved players/clubs, published competition, public_profile_approved and guardian consent.
   - Verify adult/minor consent policy and ensure statistics include only completed fixtures.

4. public.rtl_senior_standings
   - Returns approved clubs and standings in published competitions.
   - Match aggregation uses completed fixtures.

5. public.rtl_youth_player_statistics
   - Returns youth player names, teams, competition, appearances, minutes, goals and assists.
   - Filters approved player registration, approved organisation and competition entry, published competition, public_profile_approved and guardian consent.
   - Review minor data minimisation. Consider whether public statistics need to expose player names for all eligible profiles.

6. public.rtl_youth_standings
   - Returns active teams and standings in published competitions with approved organisations and entries.
   - Match aggregation requires published fixtures with full_time status.

The views have security_barrier=true. This is not equivalent to security_invoker=true and does not make underlying RLS apply to the caller.

### RTL app view

7. rtl_app.league_standings
   - SECURITY DEFINER view.
   - SELECT granted to authenticated, not anon.
   - Aggregates completed fixtures in rtl_app and returns team standings.
   - Confirm the older rtl_app schema is still required by the release app before changing grants or view security.

## 2. SECURITY DEFINER functions executable by anon

The inventory identified these public functions with anon EXECUTE:
- rtl_assign_organization_code(), trigger function.
- rtl_assign_player_code(), trigger function.
- rtl_audit_player_record_changes(), trigger function.
- rtl_guard_matchday_team_sheet_review(), trigger function.
- rtl_guard_senior_official_update(), trigger function.
- rtl_guard_youth_official_update(), trigger function.
- rtl_reset_matchday_review_on_selection_change(), trigger function.
- rtl_validate_matchday_selection(), trigger function.
- rtl_team_is_public(uuid), returns a boolean based on team, entry, organisation and competition publication state.
- rtl_app.current_user_role(), reads the current user's active role.
- rtl_app.generate_player_id(), trigger function.

Interpretation:
- Trigger functions should not normally be callable as ordinary RPCs. Their anon EXECUTE grants are unnecessary exposure and should be revoked if dependency checks confirm no legitimate direct calls.
- rtl_team_is_public(uuid) discloses a boolean publication state. It does not return private row content, but public access should be intentional.
- rtl_app.current_user_role() returns the active role for auth.uid(); anon receives null when no authenticated UID exists. Its grant should still be scoped to intended callers.
- rtl_app.generate_player_id() is a trigger helper and should not be a public RPC.

Do not blanket-revoke EXECUTE. First inspect dependencies, PostgREST exposure, app call sites and trigger bindings. Revoke only functions whose direct public invocation is unnecessary, retaining trigger execution behaviour.

## 3. Tables previously flagged as RLS enabled with no policies

The earlier inventory listed rtl_fan_payments, rtl_fan_votes and rtl_push_subscriptions as RLS-enabled tables with no policies.

The current catalog query did not find these table names in public or rtl_app. This means the prior finding is not confirmed in the current staging catalog. It may reflect renamed, removed or different-schema objects. Do not create policies or alter tables based on the stale inventory. Reconcile current table inventory first.

## 4. Remediation order

1. Confirm all seven views are used by the current release app and identify intended public fields.
2. For views that must remain public, prefer SECURITY INVOKER where supported and compatible, then add precise underlying RLS policies for the intended public records.
3. If a SECURITY DEFINER view is retained, document the data exposure and ensure its SQL predicates are complete, minimal and tested.
4. Review all anon-executable trigger functions and revoke direct EXECUTE where safe. Trigger execution should remain intact.
5. Review rtl_team_is_public and rtl_app.current_user_role grants and call sites.
6. Re-run Supabase security linter and test anonymous and authenticated queries for both allowed and forbidden records.
7. Preserve current app functionality and public standings/profile behaviour.

## 5. Tests required before marking fixed

- Anonymous user sees only approved and explicitly public player profiles with consent.
- Anonymous user cannot see pending, rejected, suspended, non-consented or unpublished player records through any view.
- Anonymous user sees only approved clubs in published competitions.
- Youth and senior statistics contain no records outside approved public scope.
- Authenticated users receive no broader access than intended through the views.
- Direct RPC attempts against trigger helper functions fail after grant remediation.
- rtl_team_is_public returns expected results only for published, approved teams and does not disclose extra data.
- rtl_app standings remain available only to intended authenticated roles.
- Existing public pages and standings render correctly after any security-invoker/RLS change.

## 6. Batch 24 result

Completed:
- Retrieved all seven flagged view definitions.
- Confirmed grants and view options.
- Reviewed anon-executable SECURITY DEFINER function inventory.
- Rechecked previously flagged no-policy tables.
- Documented risk and a safe remediation order.

Not performed:
- No SQL changes or grant changes.
- No source changes.
- No production changes.
- No runtime role-based access tests.
- No deployment.

Launch status: security review remains open. The linter's seven critical view findings must be resolved or formally justified with role-based tests before launch.
