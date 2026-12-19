-- RTL Batch 37: explicit substitution-window tracking.
-- REVIEW ONLY. Apply after Batch 32 and the corrected Batch 34 in disposable QA.
-- Never execute on either existing Supabase project.
begin;

alter table public.rtl_senior_match_substitutions
  add column substitution_window_number integer not null default 1
    check (substitution_window_number between 1 and 10);

create index rtl_senior_substitutions_fixture_club_window_idx
  on public.rtl_senior_match_substitutions(fixture_id,club_id,substitution_window_number);

drop function if exists public.rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer);
create or replace function public.rtl_senior_record_substitution(
  p_fixture_id uuid,p_club_id uuid,p_player_off uuid,p_player_on uuid,
  p_client_event_id uuid,p_minute integer,p_added_time integer default 0,
  p_window_number integer default 1
) returns public.rtl_senior_match_substitutions
language plpgsql security definer set search_path=public,pg_temp
as $$
declare f public.rtl_senior_fixtures%rowtype;
declare st public.rtl_senior_match_states%rowtype;
declare sid uuid;
declare off_row public.rtl_senior_team_sheet_players%rowtype;
declare on_row public.rtl_senior_team_sheet_players%rowtype;
declare elapsed integer;
declare result_row public.rtl_senior_match_substitutions%rowtype;
declare used_subs integer;
declare used_windows integer;
declare extra_subs integer;
declare is_extra boolean;
declare existing_window integer;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then
    raise exception 'Not authorised for this fixture.';
  end if;
  if p_client_event_id is null or p_player_off=p_player_on then
    raise exception 'Invalid substitution request.';
  end if;
  if p_window_number is null or p_window_number<1 or p_window_number>10 then
    raise exception 'Invalid substitution window number.';
  end if;

  select * into f from public.rtl_senior_fixtures where id=p_fixture_id for update;
  if not found then raise exception 'Fixture not found.'; end if;
  select * into st from public.rtl_senior_match_states where fixture_id=p_fixture_id for update;

  -- A repeated network request must return the original substitution even if
  -- the clock or match phase has moved on. Reject key reuse with changed data.
  select * into result_row from public.rtl_senior_match_substitutions
    where fixture_id=p_fixture_id and client_event_id=p_client_event_id;
  if found then
    if result_row.club_id is distinct from p_club_id
       or result_row.player_off_id is distinct from p_player_off
       or result_row.player_on_id is distinct from p_player_on
       or result_row.minute is distinct from p_minute
       or result_row.added_time_minute is distinct from coalesce(p_added_time,0)
       or result_row.substitution_window_number is distinct from p_window_number then
      raise exception 'Substitution idempotency key reused with a different payload.';
    end if;
    return result_row;
  end if;

  if st.period_code not in ('first_half','second_half','extra_time_first_half','extra_time_second_half') then
    raise exception 'Substitutions require a running match period.';
  end if;
  if p_club_id not in (f.home_club_id,f.away_club_id) then
    raise exception 'Club is not a fixture participant.';
  end if;
  if p_minute is null or p_minute not between 0 and 150
     or coalesce(p_added_time,0) not between 0 and 30 then
    raise exception 'Invalid substitution time.';
  end if;
  is_extra:=st.period_code in ('extra_time_first_half','extra_time_second_half');
  if not is_extra and p_window_number>st.max_substitution_windows then
    raise exception 'Substitution window exceeds the configured regulation limit.';
  end if;
  if is_extra and p_window_number>st.max_substitution_windows+1 then
    raise exception 'Substitution window exceeds the configured extra-time allowance.';
  end if;

  select id into sid from public.rtl_senior_team_sheets
    where fixture_id=p_fixture_id and club_id=p_club_id and review_status='approved'
    for update;
  if sid is null then raise exception 'Approved team sheet not found.'; end if;

  select * into off_row from public.rtl_senior_team_sheet_players
    where team_sheet_id=sid and player_id=p_player_off for update;
  select * into on_row from public.rtl_senior_team_sheet_players
    where team_sheet_id=sid and player_id=p_player_on for update;
  if off_row.id is null or on_row.id is null or not off_row.is_active
     or on_row.is_active or on_row.is_starting then
    raise exception 'Outgoing player must be active and incoming player must be an unused substitute.';
  end if;
  if exists(select 1 from public.rtl_senior_match_substitutions
    where fixture_id=p_fixture_id and (player_off_id=p_player_off or player_on_id=p_player_on)) then
    raise exception 'A player in this substitution has already been substituted.';
  end if;

  select count(*),
    count(distinct substitution_window_number)
      filter(where period_code in ('first_half','second_half')),
    count(*) filter(where period_code in ('extra_time_first_half','extra_time_second_half'))
  into used_subs,used_windows,extra_subs
  from public.rtl_senior_match_substitutions
  where fixture_id=p_fixture_id and club_id=p_club_id;

  if used_subs>=st.max_substitutions_per_team
       +case when is_extra then st.max_extra_time_substitutions else 0 end then
    raise exception 'Team substitution limit reached.';
  end if;
  if is_extra and extra_subs>=st.max_extra_time_substitutions then
    raise exception 'Extra-time substitution allowance reached.';
  end if;

  select count(distinct substitution_window_number) into used_windows
  from public.rtl_senior_match_substitutions
  where fixture_id=p_fixture_id and club_id=p_club_id
    and period_code in ('first_half','second_half');
  if not is_extra and not exists(
    select 1 from public.rtl_senior_match_substitutions
    where fixture_id=p_fixture_id and club_id=p_club_id
      and substitution_window_number=p_window_number
      and period_code in ('first_half','second_half')
  ) and used_windows>=st.max_substitution_windows then
    raise exception 'No regulation substitution windows remain.';
  end if;

  if is_extra and not exists(
    select 1 from public.rtl_senior_match_substitutions
    where fixture_id=p_fixture_id and club_id=p_club_id
      and substitution_window_number=p_window_number
      and period_code in ('extra_time_first_half','extra_time_second_half')
  ) and used_windows>=st.max_substitution_windows then
    raise exception 'Regulation substitution windows exhausted. Use the extra-time window.';
  end if;

  elapsed:=st.elapsed_seconds+case when st.clock_started_at is null then 0
    else greatest(0,floor(extract(epoch from(clock_timestamp()-st.clock_started_at)))::integer) end;
  update public.rtl_senior_team_sheet_players
    set is_active=false,left_at_seconds=elapsed where id=off_row.id;
  update public.rtl_senior_team_sheet_players
    set is_active=true,entered_at_seconds=elapsed where id=on_row.id;

  insert into public.rtl_senior_match_substitutions(
    fixture_id,club_id,player_off_id,player_on_id,period_code,elapsed_seconds,
    minute,added_time_minute,client_event_id,recorded_by,substitution_window_number
  ) values (
    p_fixture_id,p_club_id,p_player_off,p_player_on,st.period_code,elapsed,
    p_minute,coalesce(p_added_time,0),p_client_event_id,auth.uid(),p_window_number
  ) returning * into result_row;
  return result_row;
end;
$$;

revoke all on function public.rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer,integer) from public,anon;
grant execute on function public.rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer,integer) to authenticated;

commit;

-- Required QA: same window reused across multiple substitutions; distinct
-- windows count once; fourth regulation window rejected at default limit;
-- extra-time allowance and window; invalid window; duplicate request after
-- half-time/full-time; changed payload under same key; concurrent requests.
-- Rule caveat: the application must pass one stable window number per stoppage.
-- A single window number may cover multiple substitutions at the same stoppage.
