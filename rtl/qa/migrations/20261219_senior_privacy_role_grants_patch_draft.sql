-- RTL Batch 39: senior public privacy and role-grant remediation draft.
-- REVIEW ONLY. Apply only in a disposable QA database after Batches 32 and 34.
-- Never execute against either existing RTL Supabase project or production.
begin;

-- Public team sheets must not expose player identity without explicit public
-- profile approval and recorded guardian consent. Consent is checked per player.
drop policy if exists senior_team_sheet_players_public_read
  on public.rtl_senior_team_sheet_players;
create policy senior_team_sheet_players_public_read
on public.rtl_senior_team_sheet_players
for select to anon,authenticated
using (
  exists (
    select 1
    from public.rtl_senior_team_sheets s
    join public.rtl_senior_fixtures f on f.id=s.fixture_id
    join public.rtl_competitions c on c.id=f.competition_id
    join public.rtl_senior_players p on p.id=rtl_senior_team_sheet_players.player_id
    where s.id=rtl_senior_team_sheet_players.team_sheet_id
      and s.review_status='approved' and s.is_public
      and c.is_published
      and f.status in ('scheduled','live','half_time','completed')
      and p.status='approved'
      and p.public_profile_approved is true
      and p.guardian_consent_at is not null
  )
);

-- Substitution records expose both player identities. Require consent for both.
drop policy if exists senior_substitutions_public_read
  on public.rtl_senior_match_substitutions;
create policy senior_substitutions_public_read
on public.rtl_senior_match_substitutions
for select to anon,authenticated
using (
  exists (
    select 1
    from public.rtl_senior_fixtures f
    join public.rtl_competitions c on c.id=f.competition_id
    join public.rtl_senior_players po on po.id=rtl_senior_match_substitutions.player_off_id
    join public.rtl_senior_players pi on pi.id=rtl_senior_match_substitutions.player_on_id
    where f.id=rtl_senior_match_substitutions.fixture_id
      and c.is_published and f.status in ('live','half_time','completed')
      and po.status='approved' and po.public_profile_approved is true
      and po.guardian_consent_at is not null
      and pi.status='approved' and pi.public_profile_approved is true
      and pi.guardian_consent_at is not null
  )
);

-- Shootout records expose the kicker identity. Require the same public consent.
drop policy if exists senior_shootout_public_read
  on public.rtl_senior_match_shootout_kicks;
create policy senior_shootout_public_read
on public.rtl_senior_match_shootout_kicks
for select to anon,authenticated
using (
  exists (
    select 1
    from public.rtl_senior_fixtures f
    join public.rtl_competitions c on c.id=f.competition_id
    join public.rtl_senior_players p on p.id=rtl_senior_match_shootout_kicks.player_id
    where f.id=rtl_senior_match_shootout_kicks.fixture_id
      and c.is_published and f.status in ('live','half_time','completed')
      and p.status='approved' and p.public_profile_approved is true
      and p.guardian_consent_at is not null
  )
);

-- Review-only grant tightening for trigger helpers. Trigger bindings remain
-- functional after EXECUTE is revoked from client roles. Validate dependencies
-- and app callsites in the disposable database before retaining this section.
revoke execute on function public.rtl_assign_organization_code() from anon,authenticated;
revoke execute on function public.rtl_assign_player_code() from anon,authenticated;
revoke execute on function public.rtl_audit_player_record_changes() from anon,authenticated;
revoke execute on function public.rtl_guard_matchday_team_sheet_review() from anon,authenticated;
revoke execute on function public.rtl_guard_senior_official_update() from anon,authenticated;
revoke execute on function public.rtl_guard_youth_official_update() from anon,authenticated;
revoke execute on function public.rtl_reset_matchday_review_on_selection_change() from anon,authenticated;
revoke execute on function public.rtl_validate_matchday_selection() from anon,authenticated;
revoke execute on function public.rtl_app.generate_player_id() from anon,authenticated;

-- Keep public helper and role functions out of scope until callsites and intended
-- consumers are proven. Do not blanket-revoke rtl_team_is_public or current_user_role.

commit;

-- Required QA in a disposable database:
-- A. Inspect pg_proc/pg_trigger to confirm each revoked function is attached to
--    its expected trigger and is not called directly by the release app.
-- B. As anon, test approved+consented player is visible.
-- C. As anon, test unapproved, non-consented, rejected and unpublished players
--    are invisible through team sheet, substitution and shootout policies.
-- D. As authenticated club manager, verify own club team sheet write works but
--    other club and fixture data remain inaccessible.
-- E. As assigned official, verify assigned fixture access and no unrelated fixture.
-- F. As league organiser, verify only owned competition fixtures.
-- G. As RTL Staff/Main Admin, verify expected global management access.
-- H. Test public live match scoreboard, substitutions and penalties remain usable.
