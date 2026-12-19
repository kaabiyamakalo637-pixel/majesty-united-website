-- RTL Batch 36: senior event idempotency correction.
-- REVIEW ONLY. Apply after Batch 32 and Batch 34 in a disposable QA database.
-- Never execute against either existing RTL Supabase project.
begin;

create or replace function public.rtl_senior_record_event(
  p_fixture_id uuid,p_club_id uuid,p_player_id uuid,p_related_player_id uuid,
  p_event_type text,p_minute integer,p_added_time_minute integer,
  p_notes text,p_client_event_id uuid
) returns public.rtl_senior_match_events
language plpgsql security definer
set search_path=public,pg_temp
as $$
declare f public.rtl_senior_fixtures%rowtype;
declare e public.rtl_senior_match_events%rowtype;
declare credited_club uuid;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then
    raise exception 'Not authorised for this fixture.';
  end if;
  if p_client_event_id is null then
    raise exception 'Idempotency key required.';
  end if;

  -- Serialise all event writes for this fixture, then check the idempotency key
  -- before phase or payload validation. A network retry after full-time returns
  -- the original event and never increments the score twice.
  select * into f from public.rtl_senior_fixtures
    where id=p_fixture_id for update;
  if not found then raise exception 'Fixture not found.'; end if;

  select * into e from public.rtl_senior_match_events
    where fixture_id=p_fixture_id and client_event_id=p_client_event_id;
  if found then
    if e.club_id is distinct from p_club_id
       or e.player_id is distinct from p_player_id
       or e.related_player_id is distinct from p_related_player_id
       or e.event_type is distinct from p_event_type
       or e.minute is distinct from p_minute
       or e.added_time_minute is distinct from coalesce(p_added_time_minute,0)
       or e.notes is distinct from p_notes then
      raise exception 'Idempotency key was already used for a different event payload.';
    end if;
    return e;
  end if;

  if f.status not in ('live','half_time') then
    raise exception 'Fixture is not accepting new match events.';
  end if;
  if p_club_id not in (f.home_club_id,f.away_club_id) then
    raise exception 'Event club is not a fixture participant.';
  end if;
  if p_event_type not in ('goal','own_goal','penalty_goal','yellow_card','red_card','second_yellow','substitution','penalty_missed') then
    raise exception 'Unsupported event type.';
  end if;
  if p_minute is null or p_minute not between 0 and 150
     or coalesce(p_added_time_minute,0) not between 0 and 30 then
    raise exception 'Invalid event time.';
  end if;
  if p_player_id is not null and not exists(
    select 1 from public.rtl_senior_players
    where id=p_player_id and club_id=p_club_id and status='approved'
  ) then raise exception 'Player is not an approved member of the event club.'; end if;
  if p_related_player_id is not null and not exists(
    select 1 from public.rtl_senior_players
    where id=p_related_player_id and club_id=p_club_id and status='approved'
  ) then raise exception 'Related player is not an approved member of the event club.'; end if;

  insert into public.rtl_senior_match_events(
    fixture_id,club_id,player_id,related_player_id,event_type,minute,
    added_time_minute,notes,recorded_by,client_event_id
  ) values (
    p_fixture_id,p_club_id,p_player_id,p_related_player_id,p_event_type,
    p_minute,coalesce(p_added_time_minute,0),p_notes,auth.uid(),p_client_event_id
  ) returning * into e;

  if p_event_type in ('goal','penalty_goal') then
    credited_club:=p_club_id;
  elsif p_event_type='own_goal' then
    credited_club:=case when p_club_id=f.home_club_id then f.away_club_id else f.home_club_id end;
  end if;

  if credited_club=f.home_club_id then
    update public.rtl_senior_fixtures
    set home_score=coalesce(home_score,0)+1,updated_at=clock_timestamp()
    where id=p_fixture_id;
  elsif credited_club=f.away_club_id then
    update public.rtl_senior_fixtures
    set away_score=coalesce(away_score,0)+1,updated_at=clock_timestamp()
    where id=p_fixture_id;
  end if;
  return e;
end;
$$;

revoke all on function public.rtl_senior_record_event(uuid,uuid,uuid,uuid,text,integer,integer,text,uuid) from public,anon;
grant execute on function public.rtl_senior_record_event(uuid,uuid,uuid,uuid,text,integer,integer,text,uuid) to authenticated;

commit;

-- Test cases for isolated PostgreSQL QA:
-- 1. Same idempotency key and identical payload during live returns one event.
-- 2. Retry identical payload after full-time returns original event.
-- 3. Same key with changed event type/player/minute/club/notes is rejected.
-- 4. Two concurrent identical requests create one event and one score increment.
-- 5. Two concurrent different goal events serialize and increment twice.
-- 6. Failed insert or score update rolls back the complete transaction.
