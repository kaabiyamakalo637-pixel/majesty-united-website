-- RTL Batch 33: transactional senior match RPC draft.
-- REVIEW ONLY. Requires Batch 32 foundation migration in an isolated QA DB.
-- Never execute against either existing Supabase project or production.
begin;

-- A. Match phase transition. state_version protects against stale organiser screens.
create or replace function public.rtl_senior_transition_match(
  p_fixture_id uuid,
  p_action text,
  p_expected_version bigint
) returns public.rtl_senior_match_states
language plpgsql security definer
set search_path=public,pg_temp
as $$
declare s public.rtl_senior_match_states%rowtype;
declare next_period text;
declare next_fixture_status text;
declare elapsed_now integer;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then
    raise exception 'Not authorised for this fixture.';
  end if;

  insert into public.rtl_senior_match_states(fixture_id)
  values (p_fixture_id) on conflict (fixture_id) do nothing;

  select * into s from public.rtl_senior_match_states
  where fixture_id=p_fixture_id for update;

  if s.state_version <> p_expected_version then
    raise exception 'Match state changed on another device. Refresh and retry.';
  end if;

  elapsed_now := s.elapsed_seconds;
  if s.clock_started_at is not null then
    elapsed_now := elapsed_now + greatest(0, floor(extract(epoch from (clock_timestamp()-s.clock_started_at)))::integer);
  end if;

  next_period := s.period_code;
  next_fixture_status := 'live';

  case p_action
    when 'kickoff_first' then
      if s.period_code <> 'scheduled' then raise exception 'First-half kickoff is invalid in this phase.'; end if;
      next_period := 'first_half'; elapsed_now := 0;
    when 'pause' then
      if s.period_code not in ('first_half','second_half','extra_time_first_half','extra_time_second_half') then raise exception 'Only a running period can pause.'; end if;
      next_period := 'paused';
    when 'resume' then
      if s.period_code <> 'paused' then raise exception 'Match is not paused.'; end if;
      raise exception 'Resume requires the previous running period. Use rtl_senior_resume_match after Batch 33.1 adds paused_from_period.';
    when 'half_time' then
      if s.period_code <> 'first_half' or elapsed_now < s.first_half_minutes*60 then raise exception 'First-half duration has not elapsed.'; end if;
      next_period := 'half_time';
    when 'kickoff_second' then
      if s.period_code <> 'half_time' then raise exception 'Second-half kickoff requires half-time.'; end if;
      next_period := 'second_half';
    when 'end_normal' then
      if s.period_code <> 'second_half' or elapsed_now < (s.first_half_minutes+s.second_half_minutes)*60 then raise exception 'Normal time has not elapsed.'; end if;
      next_period := 'normal_time_end';
    when 'start_extra_time' then
      if s.period_code <> 'normal_time_end' then raise exception 'Extra time follows normal time.'; end if;
      next_period := 'extra_time_first_half';
    when 'extra_time_half_time' then
      if s.period_code <> 'extra_time_first_half' or elapsed_now < (s.first_half_minutes+s.second_half_minutes+s.extra_time_period_minutes)*60 then raise exception 'First extra-time period has not elapsed.'; end if;
      next_period := 'extra_time_half_time';
    when 'extra_time_second' then
      if s.period_code <> 'extra_time_half_time' then raise exception 'Second extra-time period requires extra-time half-time.'; end if;
      next_period := 'extra_time_second_half';
    when 'end_extra_time' then
      if s.period_code <> 'extra_time_second_half' or elapsed_now < (s.first_half_minutes+s.second_half_minutes+2*s.extra_time_period_minutes)*60 then raise exception 'Extra time has not elapsed.'; end if;
      next_period := 'extra_time_end';
    when 'start_penalties' then
      if s.period_code not in ('normal_time_end','extra_time_end') then raise exception 'Shootout follows normal time or extra time.'; end if;
      next_period := 'penalties';
    when 'finish' then
      if s.period_code not in ('normal_time_end','extra_time_end','penalties') then raise exception 'Match cannot finish in this phase.'; end if;
      next_period := 'completed'; next_fixture_status := 'completed';
    else raise exception 'Unknown match action.';
  end case;

  update public.rtl_senior_match_states
  set period_code=next_period,
      elapsed_seconds=elapsed_now,
      clock_started_at=case when next_period in ('first_half','second_half','extra_time_first_half','extra_time_second_half') then clock_timestamp() else null end,
      state_version=state_version+1,
      updated_by=auth.uid(),updated_at=clock_timestamp()
  where fixture_id=p_fixture_id returning * into s;

  update public.rtl_senior_fixtures
  set status=case when next_period='half_time' then 'half_time' when next_fixture_status='completed' then 'completed' else 'live' end,
      updated_at=clock_timestamp()
  where id=p_fixture_id;

  return s;
end;
$$;

-- B. Submit or update team sheet. Caller must own the club.
create or replace function public.rtl_senior_submit_team_sheet(
  p_fixture_id uuid,
  p_club_id uuid,
  p_players jsonb
) returns uuid
language plpgsql security definer
set search_path=public,pg_temp
as $$
declare sid uuid;
declare starters integer;
declare total_players integer;
declare captains integer;
declare keepers integer;
begin
  if not public.rtl_senior_can_manage_club(p_club_id) then raise exception 'Not authorised for this club.'; end if;
  if jsonb_typeof(p_players) <> 'array' or jsonb_array_length(p_players)=0 then raise exception 'Player list is required.'; end if;
  if not exists(select 1 from public.rtl_senior_fixtures f where f.id=p_fixture_id and p_club_id in (f.home_club_id,f.away_club_id) and f.status in ('draft','scheduled')) then
    raise exception 'Club is not a participant or fixture is locked.';
  end if;

  select count(*),
         count(*) filter(where coalesce((x->>'is_starting')::boolean,false)),
         count(*) filter(where coalesce((x->>'is_captain')::boolean,false)),
         count(*) filter(where coalesce((x->>'is_goalkeeper')::boolean,false))
  into total_players,starters,captains,keepers
  from jsonb_array_elements(p_players) x;

  if starters<>11 or captains<>1 or keepers<>1 then raise exception 'Select exactly 11 starters, one captain and one goalkeeper.'; end if;
  if exists(select 1 from jsonb_array_elements(p_players) x where nullif(x->>'player_id','') is null or nullif(x->>'shirt_number','') is null) then
    raise exception 'Every player requires an ID and shirt number.';
  end if;
  if (select count(distinct x->>'player_id') from jsonb_array_elements(p_players) x)<>total_players
     or (select count(distinct x->>'shirt_number') from jsonb_array_elements(p_players) x)<>total_players then
    raise exception 'Duplicate player or shirt number.';
  end if;
  if exists(
    select 1 from jsonb_array_elements(p_players) x
    left join public.rtl_senior_players p on p.id=(x->>'player_id')::uuid
    where p.id is null or p.club_id<>p_club_id or p.status<>'approved'
  ) then raise exception 'Every selected player must be approved and belong to this club.'; end if;

  insert into public.rtl_senior_team_sheets(fixture_id,club_id,submitted_by,submitted_at,review_status,is_public,reviewed_by,reviewed_at)
  values(p_fixture_id,p_club_id,auth.uid(),clock_timestamp(),'submitted',false,null,null)
  on conflict(fixture_id,club_id) do update
    set submitted_by=excluded.submitted_by,submitted_at=excluded.submitted_at,
        review_status='submitted',is_public=false,reviewed_by=null,reviewed_at=null,
        updated_at=clock_timestamp()
  returning id into sid;

  delete from public.rtl_senior_team_sheet_players where team_sheet_id=sid;
  insert into public.rtl_senior_team_sheet_players(team_sheet_id,player_id,is_starting,shirt_number,is_captain,is_goalkeeper,display_order)
  select sid,(x->>'player_id')::uuid,coalesce((x->>'is_starting')::boolean,false),
         (x->>'shirt_number')::integer,coalesce((x->>'is_captain')::boolean,false),
         coalesce((x->>'is_goalkeeper')::boolean,false),coalesce((x->>'display_order')::integer,0)
  from jsonb_array_elements(p_players) x;
  return sid;
end;
$$;

-- C. Review team sheet. Only competition managers/organisers, never club managers.
create or replace function public.rtl_senior_review_team_sheet(
  p_team_sheet_id uuid,
  p_decision text,
  p_note text default null,
  p_publish boolean default false
) returns public.rtl_senior_team_sheets
language plpgsql security definer
set search_path=public,pg_temp
as $$
declare s public.rtl_senior_team_sheets%rowtype;
declare n_starters integer;
declare n_captains integer;
declare n_keepers integer;
begin
  select * into s from public.rtl_senior_team_sheets where id=p_team_sheet_id for update;
  if not found then raise exception 'Team sheet not found.'; end if;
  if not public.rtl_senior_can_manage_fixture(s.fixture_id) then raise exception 'Not authorised to review this team sheet.'; end if;
  if p_decision not in ('approved','rejected','rectification_requested') then raise exception 'Invalid review decision.'; end if;
  if p_decision<>'approved' and nullif(trim(coalesce(p_note,'')),'') is null then raise exception 'A review note is required.'; end if;

  if p_decision='approved' then
    select count(*) filter(where is_starting),count(*) filter(where is_captain),count(*) filter(where is_goalkeeper)
    into n_starters,n_captains,n_keepers
    from public.rtl_senior_team_sheet_players where team_sheet_id=p_team_sheet_id;
    if n_starters<>11 or n_captains<>1 or n_keepers<>1 then raise exception 'Sheet requires 11 starters, one captain and one goalkeeper.'; end if;
    if exists(
      select 1 from public.rtl_senior_team_sheet_players a
      join public.rtl_senior_team_sheets sa on sa.id=a.team_sheet_id
      join public.rtl_senior_team_sheet_players b on b.player_id=a.player_id and b.team_sheet_id<>a.team_sheet_id
      join public.rtl_senior_team_sheets sb on sb.id=b.team_sheet_id and sb.fixture_id=sa.fixture_id
      where a.team_sheet_id=p_team_sheet_id
    ) then raise exception 'A player appears in both team sheets.'; end if;
  end if;

  update public.rtl_senior_team_sheets
  set review_status=p_decision,is_public=(p_decision='approved' and p_publish),
      reviewed_by=auth.uid(),reviewed_at=clock_timestamp(),review_note=p_note,updated_at=clock_timestamp()
  where id=p_team_sheet_id returning * into s;
  return s;
end;
$$;

-- D. Record event once and update score atomically.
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
declare score_delta integer:=0;
declare credited_club uuid;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then raise exception 'Not authorised for this fixture.'; end if;
  if p_client_event_id is null then raise exception 'Idempotency key required.'; end if;
  select * into f from public.rtl_senior_fixtures where id=p_fixture_id for update;
  if f.status not in ('live','half_time') then raise exception 'Fixture is not accepting match events.'; end if;
  if p_club_id not in (f.home_club_id,f.away_club_id) then raise exception 'Event club is not a fixture participant.'; end if;
  if p_event_type not in ('goal','own_goal','penalty_goal','yellow_card','red_card','second_yellow','substitution','penalty_missed') then raise exception 'Unsupported event type.'; end if;
  if p_minute not between 0 and 150 or coalesce(p_added_time_minute,0) not between 0 and 30 then raise exception 'Invalid event time.'; end if;
  if p_player_id is not null and not exists(select 1 from public.rtl_senior_players where id=p_player_id and club_id=p_club_id and status='approved') then raise exception 'Player is not an approved member of the event club.'; end if;
  if p_related_player_id is not null and not exists(select 1 from public.rtl_senior_players where id=p_related_player_id and club_id=p_club_id and status='approved') then raise exception 'Related player is not an approved member of the event club.'; end if;

  select * into e from public.rtl_senior_match_events where fixture_id=p_fixture_id and client_event_id=p_client_event_id;
  if found then return e; end if;

  insert into public.rtl_senior_match_events(fixture_id,club_id,player_id,related_player_id,event_type,minute,added_time_minute,notes,recorded_by,client_event_id)
  values(p_fixture_id,p_club_id,p_player_id,p_related_player_id,p_event_type,p_minute,coalesce(p_added_time_minute,0),p_notes,auth.uid(),p_client_event_id)
  returning * into e;

  if p_event_type in ('goal','penalty_goal') then credited_club:=p_club_id;
  elsif p_event_type='own_goal' then credited_club:=case when p_club_id=f.home_club_id then f.away_club_id else f.home_club_id end;
  end if;

  if credited_club=f.home_club_id then update public.rtl_senior_fixtures set home_score=coalesce(home_score,0)+1,updated_at=clock_timestamp() where id=p_fixture_id;
  elsif credited_club=f.away_club_id then update public.rtl_senior_fixtures set away_score=coalesce(away_score,0)+1,updated_at=clock_timestamp() where id=p_fixture_id;
  end if;
  return e;
end;
$$;

-- E. Shootout kick. Alternation and per-round uniqueness are transactionally checked.
create or replace function public.rtl_senior_record_shootout_kick(
  p_fixture_id uuid,p_club_id uuid,p_player_id uuid,p_result text,
  p_client_event_id uuid
) returns public.rtl_senior_match_shootout_kicks
language plpgsql security definer
set search_path=public,pg_temp
as $$
declare st public.rtl_senior_match_states%rowtype;
declare f public.rtl_senior_fixtures%rowtype;
declare last_kick public.rtl_senior_match_shootout_kicks%rowtype;
declare seq integer;
declare rnd integer;
declare eligible_count integer;
declare used_in_round integer;
declare k public.rtl_senior_match_shootout_kicks%rowtype;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then raise exception 'Not authorised for this fixture.'; end if;
  select * into f from public.rtl_senior_fixtures where id=p_fixture_id for update;
  select * into st from public.rtl_senior_match_states where fixture_id=p_fixture_id for update;
  if st.period_code<>'penalties' then raise exception 'Fixture is not in penalty shootout.'; end if;
  if p_result not in ('scored','missed','saved','woodwork') or p_client_event_id is null then raise exception 'Invalid kick result or idempotency key.'; end if;

  select * into k from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id and client_event_id=p_client_event_id;
  if found then return k; end if;

  if p_club_id not in (f.home_club_id,f.away_club_id) then raise exception 'Kicking club is not a fixture participant.'; end if;
  if not exists(
    select 1 from public.rtl_senior_team_sheet_players tsp
    join public.rtl_senior_team_sheets ts on ts.id=tsp.team_sheet_id
    join public.rtl_senior_players p on p.id=tsp.player_id
    where ts.fixture_id=p_fixture_id and ts.club_id=p_club_id
      and ts.review_status='approved' and tsp.player_id=p_player_id
      and p.status='approved'
      and not exists(select 1 from public.rtl_senior_match_substitutions sub
        where sub.fixture_id=p_fixture_id and sub.player_off_id=p_player_id)
  ) then raise exception 'Kicker is not eligible in the approved matchday squad.'; end if;

  select * into last_kick from public.rtl_senior_match_shootout_kicks
  where fixture_id=p_fixture_id order by sequence_number desc limit 1;
  seq:=coalesce(last_kick.sequence_number,0)+1;
  if last_kick.id is not null and last_kick.club_id=p_club_id then raise exception 'Teams must alternate kicks.'; end if;

  select count(*) into eligible_count from public.rtl_senior_team_sheet_players tsp
  join public.rtl_senior_team_sheets ts on ts.id=tsp.team_sheet_id
  where ts.fixture_id=p_fixture_id and ts.club_id=p_club_id and ts.review_status='approved'
    and not exists(select 1 from public.rtl_senior_match_substitutions sub
      where sub.fixture_id=p_fixture_id and sub.player_off_id=tsp.player_id);
  if eligible_count=0 then raise exception 'No eligible kickers.'; end if;
  rnd:=((seq-1)/(least(eligible_count,11)))+1;
  used_in_round:=((seq-1)%(least(eligible_count,11)))+1;
  if exists(select 1 from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id and round_number=rnd and player_id=p_player_id) then
    raise exception 'Player has already taken a kick in this round.';
  end if;
  if used_in_round>eligible_count then raise exception 'No unused eligible kicker remains in this round.'; end if;

  insert into public.rtl_senior_match_shootout_kicks(fixture_id,sequence_number,round_number,club_id,player_id,result,client_event_id,recorded_by)
  values(p_fixture_id,seq,rnd,p_club_id,p_player_id,p_result,p_client_event_id,auth.uid())
  returning * into k;
  return k;
end;
$$;

revoke all on function public.rtl_senior_transition_match(uuid,text,bigint) from public,anon;
revoke all on function public.rtl_senior_submit_team_sheet(uuid,uuid,jsonb) from public,anon;
revoke all on function public.rtl_senior_review_team_sheet(uuid,text,text,boolean) from public,anon;
revoke all on function public.rtl_senior_record_event(uuid,uuid,uuid,uuid,text,integer,integer,text,uuid) from public,anon;
revoke all on function public.rtl_senior_record_shootout_kick(uuid,uuid,uuid,text,uuid) from public,anon;
grant execute on function public.rtl_senior_transition_match(uuid,text,bigint) to authenticated;
grant execute on function public.rtl_senior_submit_team_sheet(uuid,uuid,jsonb) to authenticated;
grant execute on function public.rtl_senior_review_team_sheet(uuid,text,text,boolean) to authenticated;
grant execute on function public.rtl_senior_record_event(uuid,uuid,uuid,uuid,text,integer,integer,text,uuid) to authenticated;
grant execute on function public.rtl_senior_record_shootout_kick(uuid,uuid,uuid,text,uuid) to authenticated;

commit;

-- Review blockers:
-- 1. Pause/resume needs paused_from_period. Do not deploy until added and tested.
-- 2. Shootout round calculation must be redesigned around both teams' eligible
--    counts and sudden-death rules. Current draft prevents same-player repeats
--    within round but is not complete tournament-grade clinch logic.
-- 3. Substitution RPC is not included until active lineup state is represented.
-- 4. Team sheet submit uses RLS helper, but cross-club duplicate prevention is
--    rechecked at approval. Concurrent approvals need fixture-level locking.
-- 5. Score/event idempotency must be concurrency-tested on isolated QA.
