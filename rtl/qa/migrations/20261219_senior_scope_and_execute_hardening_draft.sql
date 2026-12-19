-- RTL Batch 69: senior fixture/club integrity and EXECUTE privilege hardening.
-- REVIEW ONLY. Requires Batches 32-39 in an isolated disposable QA database.
-- Never execute against existing RTL staging, recovery or production projects.

begin;

-- 1. Team-sheet parent must name one of the two clubs in its fixture.
create or replace function public.rtl_senior_guard_team_sheet_fixture_club()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  fixture_home uuid;
  fixture_away uuid;
begin
  select home_club_id, away_club_id
    into fixture_home, fixture_away
  from public.rtl_senior_fixtures
  where id = new.fixture_id;

  if not found then
    raise exception 'Senior fixture does not exist.';
  end if;

  if new.club_id is distinct from fixture_home
     and new.club_id is distinct from fixture_away then
    raise exception 'Team sheet club must be a participant in the fixture.';
  end if;

  return new;
end;
$$;

drop trigger if exists rtl_senior_team_sheet_fixture_club_guard
  on public.rtl_senior_team_sheets;

create trigger rtl_senior_team_sheet_fixture_club_guard
before insert or update of fixture_id, club_id
on public.rtl_senior_team_sheets
for each row
execute function public.rtl_senior_guard_team_sheet_fixture_club();

-- 2. Substitution rows must match fixture, club and both players.
create or replace function public.rtl_senior_guard_substitution_scope()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  fixture_home uuid;
  fixture_away uuid;
  off_club uuid;
  on_club uuid;
begin
  select home_club_id, away_club_id
    into fixture_home, fixture_away
  from public.rtl_senior_fixtures
  where id = new.fixture_id;

  select club_id into off_club
  from public.rtl_senior_players where id = new.player_off_id;

  select club_id into on_club
  from public.rtl_senior_players where id = new.player_on_id;

  if not found or fixture_home is null then
    raise exception 'Fixture or substitution player does not exist.';
  end if;

  if new.club_id is distinct from fixture_home
     and new.club_id is distinct from fixture_away then
    raise exception 'Substitution club is not a fixture participant.';
  end if;

  if off_club is distinct from new.club_id
     or on_club is distinct from new.club_id then
    raise exception 'Both substitution players must belong to the selected club.';
  end if;

  if not exists (
    select 1
    from public.rtl_senior_team_sheets s
    join public.rtl_senior_team_sheet_players p
      on p.team_sheet_id = s.id
    where s.fixture_id = new.fixture_id
      and s.club_id = new.club_id
      and s.review_status = 'approved'
      and p.player_id = new.player_off_id
  ) or not exists (
    select 1
    from public.rtl_senior_team_sheets s
    join public.rtl_senior_team_sheet_players p
      on p.team_sheet_id = s.id
    where s.fixture_id = new.fixture_id
      and s.club_id = new.club_id
      and s.review_status = 'approved'
      and p.player_id = new.player_on_id
  ) then
    raise exception 'Both substitution players must be selected on the approved team sheet.';
  end if;

  return new;
end;
$$;

drop trigger if exists rtl_senior_substitution_scope_guard
  on public.rtl_senior_match_substitutions;

create trigger rtl_senior_substitution_scope_guard
before insert or update of fixture_id, club_id, player_off_id, player_on_id
on public.rtl_senior_match_substitutions
for each row
execute function public.rtl_senior_guard_substitution_scope();

-- 3. Shootout rows must match fixture, club and approved team sheet.
create or replace function public.rtl_senior_guard_shootout_scope()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  fixture_home uuid;
  fixture_away uuid;
  player_club uuid;
begin
  select home_club_id, away_club_id
    into fixture_home, fixture_away
  from public.rtl_senior_fixtures
  where id = new.fixture_id;

  select club_id into player_club
  from public.rtl_senior_players
  where id = new.player_id;

  if fixture_home is null or player_club is null then
    raise exception 'Fixture or shootout player does not exist.';
  end if;

  if new.club_id is distinct from fixture_home
     and new.club_id is distinct from fixture_away then
    raise exception 'Shootout club is not a fixture participant.';
  end if;

  if player_club is distinct from new.club_id then
    raise exception 'Shootout player does not belong to the kicking club.';
  end if;

  if not exists (
    select 1
    from public.rtl_senior_team_sheets s
    join public.rtl_senior_team_sheet_players p
      on p.team_sheet_id = s.id
    where s.fixture_id = new.fixture_id
      and s.club_id = new.club_id
      and s.review_status = 'approved'
      and p.player_id = new.player_id
  ) then
    raise exception 'Shootout player is not on the approved team sheet.';
  end if;

  return new;
end;
$$;

drop trigger if exists rtl_senior_shootout_scope_guard
  on public.rtl_senior_match_shootout_kicks;

create trigger rtl_senior_shootout_scope_guard
before insert or update of fixture_id, club_id, player_id
on public.rtl_senior_match_shootout_kicks
for each row
execute function public.rtl_senior_guard_shootout_scope();

-- 4. Remove default PUBLIC/anon execution from senior authorisation helpers.
-- Authenticated access is retained because staff RLS policies call these helpers.
revoke all on function public.rtl_senior_can_manage_fixture(uuid)
  from public, anon;
revoke all on function public.rtl_senior_can_manage_club(uuid)
  from public, anon;
revoke all on function public.rtl_senior_can_control_fixture(uuid)
  from public, anon;

grant execute on function public.rtl_senior_can_manage_fixture(uuid)
  to authenticated;
grant execute on function public.rtl_senior_can_manage_club(uuid)
  to authenticated;
grant execute on function public.rtl_senior_can_control_fixture(uuid)
  to authenticated;

-- 5. RPC access. Revoke inherited PUBLIC/anon access, then allow authenticated
-- callers. Each RPC must still enforce its own role and fixture/club checks.
revoke all on function public.rtl_senior_transition_match(uuid,text,bigint)
  from public, anon;
revoke all on function public.rtl_senior_submit_team_sheet(uuid,uuid,jsonb)
  from public, anon;
revoke all on function public.rtl_senior_review_team_sheet(uuid,text,text,boolean)
  from public, anon;
revoke all on function public.rtl_senior_resume_match(uuid,bigint)
  from public, anon;
revoke all on function public.rtl_senior_record_event(uuid,uuid,uuid,uuid,text,integer,integer,text,uuid)
  from public, anon;
revoke all on function public.rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer,integer)
  from public, anon;
revoke all on function public.rtl_senior_set_shootout_toss(uuid,uuid,text)
  from public, anon;
revoke all on function public.rtl_senior_record_shootout_kick(uuid,uuid,uuid,text,uuid)
  from public, anon;

grant execute on function public.rtl_senior_transition_match(uuid,text,bigint)
  to authenticated;
grant execute on function public.rtl_senior_submit_team_sheet(uuid,uuid,jsonb)
  to authenticated;
grant execute on function public.rtl_senior_review_team_sheet(uuid,text,text,boolean)
  to authenticated;
grant execute on function public.rtl_senior_resume_match(uuid,bigint)
  to authenticated;
grant execute on function public.rtl_senior_record_event(uuid,uuid,uuid,uuid,text,integer,integer,text,uuid)
  to authenticated;
grant execute on function public.rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer,integer)
  to authenticated;
grant execute on function public.rtl_senior_set_shootout_toss(uuid,uuid,text)
  to authenticated;
grant execute on function public.rtl_senior_record_shootout_kick(uuid,uuid,uuid,text,uuid)
  to authenticated;

-- 6. Trigger-only guards are not direct client APIs. Trigger execution does not
-- require the invoking API role to hold EXECUTE after trigger creation.
revoke all on function public.rtl_senior_guard_team_sheet_player_club()
  from public, anon, authenticated;
revoke all on function public.rtl_senior_guard_team_sheet_fixture_club()
  from public, anon, authenticated;
revoke all on function public.rtl_senior_guard_substitution_scope()
  from public, anon, authenticated;
revoke all on function public.rtl_senior_guard_shootout_scope()
  from public, anon, authenticated;

commit;

-- REQUIRED DISPOSABLE-QA TESTS:
-- 1. Reject a team sheet whose club is not home or away.
-- 2. Reject a foreign-club player on a team sheet.
-- 3. Reject substitution rows with foreign fixture, club or players.
-- 4. Reject shootout rows with foreign fixture, club or player.
-- 5. Confirm authenticated authorised RPCs work.
-- 6. Confirm anon cannot execute any write RPC or helper.
-- 7. Confirm anon public SELECT policies still expose only published,
--    consented, approved player information.
-- 8. Confirm trigger operations still work after direct EXECUTE revocation.
-- 9. Inspect pg_proc ACLs and pg_trigger dependencies after application.
-- 10. Run the complete role/JWT matrix and security linter.
