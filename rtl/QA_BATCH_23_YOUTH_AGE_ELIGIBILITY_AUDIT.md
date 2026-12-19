# RTL Batch 23: Youth Age Eligibility Audit

Status: read-only audit complete. No application or database changes.
Release baseline: cb0ac5bd3b3edc30ad81129eb10879a51c3c8986
Staging database: rmftoabjghnhqmueyvos
QA branch: qa/rtl-tournament-simulation-2026-12-19

## Executive finding

Age eligibility is not consistently enforced at the point of player approval. The release UI blocks organiser approval using a browser-side age calculation against the current date and the categories currently linked to teams. A database trigger enforces a hard-coded 1 January 2027 cutoff during matchday selection only. This is not equivalent to a database-level approval safeguard, and it is not season-configurable.

This is a launch-critical integrity gap for youth registration and approval.

## 1. Application approval path

The release app's organiser player review:
- Reads player date_of_birth and registration_status from public.rtl_players.
- Calculates age using getPlayerAgeOnDate(player.date_of_birth), with new Date() as the default reference date.
- Determines categories by looking at the organisation's current teams and their competition_age_category_id.
- Treats the player as eligible if their current age is within at least one category limit.
- Blocks approval in the UI when no valid DOB/category exists or the player is over all detected categories.
- Approves by directly updating rtl_players.registration_status from pending to approved.
- Does not update a specific rtl_player_registrations row as part of this approval action.
- Does not pass season_id, competition_id, competition_age_category_id or an eligibility date to a database approval function.

Consequences:
- UI logic uses today's date, not the competition season eligibility date.
- A player linked to multiple categories is approved if they pass any one of them, even if a particular competition registration is over age.
- The client-side check is bypassable by direct API requests unless a separate database rule blocks the update.
- Editing DOB and then approving is still governed by the client calculation, not a season-specific server calculation.

## 2. Database enforcement found

### Player registration records
public.rtl_player_registrations contains:
- player_id
- season_id
- competition_id
- competition_age_category_id
- organization_id
- registration_status
- eligibility_status
- eligibility_checked_at

Allowed eligibility_status values: eligible, over_age, unverified.
Allowed registration_status values: pending, approved, rejected, unassigned.

The table has foreign keys to players, seasons, competitions, competition age categories and organisations.

The inspected trigger inventory did not show an eligibility calculation or approval guard trigger on rtl_player_registrations. The function scan for definitions referencing date_of_birth, eligibility_status or registration_status found an audit trigger function and the matchday selection validator, but no registration approval enforcement function.

### Player approval
The inspected RLS policy set includes an organiser UPDATE policy on rtl_players, scoped through approved competition entries and rtl_can_manage_competition. This policy scopes who may update player rows. It does not itself validate DOB against the season/category on approval.

Club manager updates are restricted to pending/rejected rows and public_profile_approved=false. No database-level age condition was found in the inspected policy predicates.

### Matchday selection trigger
public.rtl_validate_matchday_selection() does enforce age at matchday selection:
- Requires an approved, active, confirmed player with DOB.
- Requires U17 or U19.
- Uses hard-coded 1 January 2027 thresholds.
- U17 rejects DOB before 2010-01-01.
- U19 rejects DOB before 2008-01-01.
- Requires a squad registration in the same organisation and competition.

This provides a useful final matchday safeguard for the 2027 thresholds, but it does not prevent an over-age player from being approved in the player register. It also does not derive the cutoff from the selected season.

## 3. Confirmed gaps

1. No database-level approval guard was identified on rtl_players or rtl_player_registrations.
2. The UI approval check uses current date, not season eligibility date.
3. The UI evaluates the organisation's current team categories rather than the exact player registration's competition age category.
4. The UI accepts eligibility in any linked category, which is unsafe where the same player is registered across different competitions/categories.
5. Matchday enforcement hard-codes 2027 DOB thresholds and will become stale for later seasons.
6. The approval action updates rtl_players.registration_status, while season/competition eligibility fields exist separately in rtl_player_registrations. Their lifecycle is not tied together by the inspected approval path.

## 4. Required corrective design

Use the exact player registration row as the unit of eligibility. The database must calculate and enforce eligibility using:
- player DOB
- registration season
- competition
- competition age category
- season eligibility date

Recommended database contract:
- Store or derive a canonical eligibility_date on rtl_seasons. For the 2027 season it must be 2027-01-01.
- Create one authoritative database eligibility function that receives or resolves the registration ID.
- On approval, lock the registration row, calculate age against the season eligibility date and category limit, and reject approval unless eligible.
- Persist eligibility_status and eligibility_checked_at.
- Ensure an over-age registration cannot transition to approved through direct REST/API updates.
- Keep player identity stable across seasons. Do not create a new rtl_players row for each season.
- Preserve separate rtl_player_registrations rows for each season/competition/category.
- Update matchday validation to use the registration's season eligibility date and category, rather than fixed 2027 literals.
- Ensure the UI displays the same database-derived eligibility result. UI feedback must be informational, while database rules remain authoritative.

## 5. Required tests

- U17 2027: DOB 2010-01-01 accepted; 2009-12-31 rejected.
- U19 2027: DOB 2008-01-01 accepted; 2007-12-31 rejected.
- Exact boundary tests must include leap-year DOBs and birthdays around the eligibility date.
- A player eligible for U19 but over age for U17 must be rejected from U17 registration even if they have another eligible registration.
- A direct REST/API attempt to approve an over-age registration must fail.
- A club manager must not approve their own pending player registration.
- A league organiser must not approve a player for an unrelated competition.
- DOB correction must recalculate all affected pending registrations and flag already approved records for review where necessary.
- A 2028 registration must use the 2028 season cutoff, not 2027.
- Re-registering a player must retain the same player ID and create a separate season/competition registration history row.

## 6. Batch 23 result

Completed:
- Inspected the release app's player approval UI.
- Inspected player and registration triggers.
- Inspected registration table columns, constraints and RLS policies.
- Inspected database functions referencing DOB and eligibility fields.
- Confirmed matchday age enforcement and its hard-coded 2027 thresholds.
- Documented the exact approval and season-eligibility gaps.

Not performed:
- No source changes.
- No SQL changes or migrations.
- No data updates.
- No deployment.
- No runtime approval test, because no isolated QA database branch is available.

Priority: resolve database-level registration eligibility before public youth registration or tournament launch.
