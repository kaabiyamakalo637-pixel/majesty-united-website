# RTL Batch 41: Seven SECURITY DEFINER Views, Definition-Level Review

Target inspected: newer staging project rmftoabjghnhqmueyvos, read-only catalog query.
Application inspected: rtl/index.html at release/rtl-stable-2026-12-16.
No SQL or source changes were made.

## Findings

All six public views have security_invoker=false, security_barrier=true, and SELECT granted to anon and authenticated. security_barrier does not make underlying RLS apply to the caller. Their predicates therefore form the effective public data boundary and require role-based tests.

### 1. public.rtl_public_player_profiles
Selected fields: player id, full name, nationality, primary position, photo path, team and competition.
Predicates: approved organisation, active team, approved competition entry, published competition, approved registration, public_profile_approved and guardian consent.
Assessment: public intent is explicit. The view exposes a storage path and direct player identity. Confirm public bucket access rules and that consent covers every returned field. Check duplicate rows where a player has multiple squad entries. Keep as definer only if public role tests prove the predicate and storage access boundary.

### 2. public.rtl_public_senior_clubs
Selected fields: club id, competition id, name, short name, location, home ground and crest.
Predicates: published competition and approved club.
Assessment: low-sensitivity public club data. A security-invoker conversion is a candidate only after underlying RLS is shown to permit exactly approved clubs in published competitions to anon. Otherwise preserve a narrowly audited definer view.

### 3. public.rtl_senior_player_statistics
Selected fields: player id/name, club id/name, appearances, minutes, goals and assists.
Predicates: published competition, approved player and club, public profile approval and guardian consent.
Assessment: identity and performance statistics are personal data, including where a senior competition includes minors. Consent gate is present. Verify event totals only count completed fixtures and verify appearance totals cannot include unapproved or unpublished fixtures. Current SQL counts appearances from completed fixtures. Event totals join completed fixtures. Keep consent gate. Review whether player names are required publicly.

### 4. public.rtl_senior_standings
Selected fields: competition, club and aggregate table statistics.
Predicates: published competition and approved club. Aggregation uses completed fixtures.
Assessment: appropriate public aggregate shape. Candidate for security-invoker after anon RLS policies are proven. It should not expose player-level data.

### 5. public.rtl_youth_player_statistics
Selected fields: player id/name, team id/name, competition name, appearances, minutes, goals and assists.
Predicates: approved player registration, approved organisation, approved competition entry, published competition, public profile approval and guardian consent.
Assessment: highest privacy sensitivity because youth identities and performance are exposed. Consent predicate exists. Important query concern: appearance_totals counts appearances joined to fixtures with published_at set, without requiring full_time status. Confirm whether live or unfinished published fixtures are intended to contribute to public statistics. event_totals also uses published fixture presence rather than completed status. This may expose provisional live statistics. Recommend public stats count completed fixtures only unless a documented product requirement says otherwise. Confirm guardian consent scope and minimise returned youth fields.

### 6. public.rtl_youth_standings
Selected fields: competition, team and aggregate standings.
Predicates: published competition, published full-time fixtures, approved organisation and approved entry, active team.
Assessment: appropriate aggregate public shape. Candidate for security-invoker after exact anon RLS policy tests. No player identity is selected.

### 7. rtl_app.league_standings
Selected fields: competition/team identifiers, team name and aggregate standings.
Security: security_invoker=false; no anon SELECT; authenticated SELECT.
Assessment: separate legacy rtl_app architecture. Do not alter until release callsites and active user roles are confirmed. No exact view-name reference was found by literal search in the release rtl/index.html source. This does not prove there are no indirect or dynamically constructed calls.

## Application callsite check
A literal search of the release rtl/index.html for all seven exact view names returned no matches. This is evidence only that the names are not hard-coded in this file. It does not rule out dynamic query builders, other scripts, API wrappers, or other routes. Do not revoke grants or drop/convert views based on this result alone.

## Remediation decisions

1. Do not blanket-convert all views to security_invoker. That would cause anon queries to depend on base-table RLS and grants. Without confirming those policies, conversion risks breaking the public website or producing inconsistent visibility.
2. Keep the six public views unchanged until a disposable QA database has seeded records for approved/public, pending, rejected, non-consented and unpublished cases.
3. Prioritise youth statistics. Confirm completed-fixture semantics and remove provisional fixture contributions if public statistics are intended to be final only.
4. Review public_player_profiles photo path against Storage bucket policies. Database view predicates do not protect a publicly readable storage object.
5. Test duplicate player/team rows and statistics correctness.
6. Confirm whether rtl_app.league_standings is used outside the current HTML file before changing its grant or security mode.
7. After tests, choose per-view remediation: security-invoker plus narrowly scoped RLS, or retain definer with documented predicates, minimal columns, restricted grants and repeatable tests.

## Verification and limits

Completed:
- Read-only catalog retrieval of all seven definitions, reloptions and anon/authenticated SELECT grants.
- Literal exact-name search in the release HTML.
- Definition-level field and predicate review.

Not completed:
- No live JWT role tests.
- No storage bucket policy verification.
- No app runtime network tracing.
- No SQL migration, grant change or source modification.
- No deployment.

Launch status: security gate remains open. The youth statistics fixture-state issue and public photo storage exposure need explicit resolution before the public data boundary is signed off.
