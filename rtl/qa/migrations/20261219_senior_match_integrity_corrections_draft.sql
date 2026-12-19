-- RTL Batch 34: senior match integrity corrections.
-- REVIEW ONLY. Apply only after Batch 32 and Batch 33 are independently reviewed
-- and installed in a disposable QA database. Never run on either existing project.
begin;

-- This migration defines a trigger guard in rtl_private. Ensure the schema
-- exists before creating the function, independent of later URR STAFFS work.
create schema if not exists rtl_private authorization postgres;
revoke all on schema rtl_private from public, anon;


-- 1. Preserve the running period when paused. Keep elapsed time frozen.
alter table public.rtl_senior_match_states
  add column paused_from_period text
  check (paused_from_period in ('first_half','second_half','extra_time_first_half','extra_time_second_half'));

-- 1b. Competition-configurable substitution limits.
alter table public.rtl_senior_match_states
  add column max_substitutions_per_team integer not null default 5 check (max_substitutions_per_team between 0 and 15),
  add column max_substitution_windows integer not null default 3 check (max_substitution_windows between 0 and 10),
  add column max_extra_time_substitutions integer not null default 1 check (max_extra_time_substitutions between 0 and 5);

-- Enforce that each selected player belongs to the club on the parent sheet.
create schema if not exists rtl_private authorization postgres;
revoke all on schema rtl_private from public, anon;
grant usage on schema rtl_private to authenticated;

create or replace function rtl_private.guard_senior_team_sheet_player_club()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare sheet_club uuid;
declare player_club uuid;
begin
  select club_id into sheet_club from public.rtl_senior_team_sheets where id=new.team_sheet_id;
  select club_id into player_club from public.rtl_senior_players where id=new.player_id;
  if sheet_club is null or player_club is null or sheet_club<>player_club then
    raise exception 'Selected player must belong to the team sheet club.';
  end if;
  return new;
end;
$$;
revoke all on function rtl_private.guard_senior_team_sheet_player_club() from public, anon, authenticated;
drop trigger if exists rtl_senior_team_sheet_player_club_guard on public.rtl_senior_team_sheet_players;
create trigger rtl_senior_team_sheet_player_club_guard
before insert or update of team_sheet_id,player_id on public.rtl_senior_team_sheet_players
for each row execute function rtl_private.guard_senior_team_sheet_player_club();

-- 2. Track active players. Starting XI active at approval; bench players inactive.
alter table public.rtl_senior_team_sheet_players
  add column is_active boolean not null default false,
  add column entered_at_seconds integer check (entered_at_seconds is null or entered_at_seconds >= 0),
  add column left_at_seconds integer check (left_at_seconds is null or left_at_seconds >= 0);

-- One active XI per approved sheet, enforced by review and substitution RPC.
-- Shootout team kick number is independent for each club and round.
alter table public.rtl_senior_match_shootout_kicks
  add column team_kick_number integer,
  add column shootout_starter_club_id uuid references public.rtl_senior_clubs(id),
  add column is_sudden_death boolean not null default false;
create unique index rtl_senior_shootout_team_kick_uidx
  on public.rtl_senior_match_shootout_kicks(fixture_id,club_id,team_kick_number)
  where team_kick_number is not null;

-- Keep shootout outcome separate from regulation score.
alter table public.rtl_senior_match_states
  add column shootout_home_score integer not null default 0 check (shootout_home_score >= 0),
  add column shootout_away_score integer not null default 0 check (shootout_away_score >= 0),
  add column shootout_winner_club_id uuid references public.rtl_senior_clubs(id),
  add column shootout_toss_winner_club_id uuid references public.rtl_senior_clubs(id),
  add column shootout_toss_choice text check (shootout_toss_choice in ('kick_first','kick_second')),
  add column shootout_first_club_id uuid references public.rtl_senior_clubs(id),
  add constraint rtl_senior_shootout_toss_complete_check check (
    (shootout_toss_winner_club_id is null and shootout_toss_choice is null and shootout_first_club_id is null)
    or (shootout_toss_winner_club_id is not null and shootout_toss_choice is not null and shootout_first_club_id is not null)
  );

-- Each stoppage window has a stable per-team identifier. Windows 1..N
-- cover regulation time. N+1 is the single extra-time window.
alter table public.rtl_senior_match_substitutions
  add column substitution_window_number integer not null
    check (substitution_window_number between 1 and 11);

-- Supporting indexes for fixture-scoped match operations and substitution window counts.
create index if not exists rtl_senior_substitutions_fixture_club_period_idx
  on public.rtl_senior_match_substitutions(fixture_id, club_id, period_code);

-- Resume exactly the period from which the match paused.
create or replace function public.rtl_senior_resume_match(
  p_fixture_id uuid,p_expected_version bigint
) returns public.rtl_senior_match_states
language plpgsql security definer set search_path = ''
as $$
declare s public.rtl_senior_match_states%rowtype;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then
    raise exception 'Not authorised for this fixture.';
  end if;
  select * into s from public.rtl_senior_match_states
    where fixture_id=p_fixture_id for update;
  if not found or s.period_code<>'paused' or s.paused_from_period is null then
    raise exception 'Paused period is missing. Match cannot resume safely.';
  end if;
  if s.state_version<>p_expected_version then
    raise exception 'Match state changed on another device. Refresh and retry.';
  end if;
  update public.rtl_senior_match_states
  set period_code=paused_from_period,paused_from_period=null,
      clock_started_at=clock_timestamp(),state_version=state_version+1,
      updated_by=auth.uid(),updated_at=clock_timestamp()
  where fixture_id=p_fixture_id returning * into s;
  update public.rtl_senior_fixtures set status='live',updated_at=clock_timestamp()
    where id=p_fixture_id;
  return s;
end;
$$;

-- Replace transition function so pause stores its origin and all other transitions
-- clear it. The existing function's validation rules remain in force.
create or replace function public.rtl_senior_transition_match(
  p_fixture_id uuid,p_action text,p_expected_version bigint
) returns public.rtl_senior_match_states
language plpgsql security definer set search_path = ''
as $$
declare s public.rtl_senior_match_states%rowtype;
declare next_period text;
declare next_status text:='live';
declare elapsed_now integer;
declare prior_period text;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then
    raise exception 'Not authorised for this fixture.';
  end if;
  perform 1 from public.rtl_senior_fixtures where id=p_fixture_id for update;
  insert into public.rtl_senior_match_states(fixture_id)
    values(p_fixture_id) on conflict(fixture_id) do nothing;
  select * into s from public.rtl_senior_match_states
    where fixture_id=p_fixture_id for update;
  if s.state_version<>p_expected_version then
    raise exception 'Match state changed on another device. Refresh and retry.';
  end if;
  elapsed_now:=s.elapsed_seconds;
  if s.clock_started_at is not null then
    elapsed_now:=elapsed_now+greatest(0,floor(extract(epoch from(clock_timestamp()-s.clock_started_at)))::integer);
  end if;
  prior_period:=s.period_code;
  next_period:=s.period_code;
  case p_action
    when 'kickoff_first' then
      if s.period_code<>'scheduled' then raise exception 'First-half kickoff is invalid.'; end if;
      next_period:='first_half'; elapsed_now:=0;
    when 'pause' then
      if s.period_code not in ('first_half','second_half','extra_time_first_half','extra_time_second_half') then raise exception 'Only a running period can pause.'; end if;
      next_period:='paused';
    when 'half_time' then
      if s.period_code<>'first_half' or elapsed_now<s.first_half_minutes*60 then raise exception 'First-half duration has not elapsed.'; end if;
      next_period:='half_time';
    when 'kickoff_second' then
      if s.period_code<>'half_time' then raise exception 'Second-half kickoff requires half-time.'; end if;
      next_period:='second_half';
    when 'end_normal' then
      if s.period_code<>'second_half' or elapsed_now<(s.first_half_minutes+s.second_half_minutes)*60 then raise exception 'Normal time has not elapsed.'; end if;
      next_period:='normal_time_end';
    when 'start_extra_time' then
      if s.period_code<>'normal_time_end' then raise exception 'Extra time follows normal time.'; end if;
      next_period:='extra_time_first_half';
    when 'extra_time_half_time' then
      if s.period_code<>'extra_time_first_half' or elapsed_now<(s.first_half_minutes+s.second_half_minutes+s.extra_time_period_minutes)*60 then raise exception 'First extra-time period has not elapsed.'; end if;
      next_period:='extra_time_half_time';
    when 'extra_time_second' then
      if s.period_code<>'extra_time_half_time' then raise exception 'Second extra-time kickoff requires extra-time half-time.'; end if;
      next_period:='extra_time_second_half';
    when 'end_extra_time' then
      if s.period_code<>'extra_time_second_half' or elapsed_now<(s.first_half_minutes+s.second_half_minutes+2*s.extra_time_period_minutes)*60 then raise exception 'Extra time has not elapsed.'; end if;
      next_period:='extra_time_end';
    when 'start_penalties' then
      if s.period_code not in ('normal_time_end','extra_time_end') then raise exception 'Shootout follows normal time or extra time.'; end if;
      if exists (select 1 from public.rtl_senior_fixtures f where f.id=p_fixture_id and coalesce(f.home_score,0)<>coalesce(f.away_score,0)) then
        raise exception 'A penalty shootout requires a level score after normal time or extra time.';
      end if;
      next_period:='penalties';
    when 'finish' then
      if s.period_code not in ('normal_time_end','extra_time_end','penalties') then raise exception 'Match cannot finish in this phase.'; end if;
      if s.period_code='penalties' and s.shootout_winner_club_id is null then raise exception 'Shootout has no confirmed winner.'; end if;
      next_period:='completed'; next_status:='completed';
    else raise exception 'Unknown action. Use rtl_senior_resume_match to resume a paused match.';
  end case;
  update public.rtl_senior_match_states
  set period_code=next_period,
      paused_from_period=case when p_action='pause' then prior_period else null end,
      elapsed_seconds=elapsed_now,
      clock_started_at=case when next_period in ('first_half','second_half','extra_time_first_half','extra_time_second_half') then clock_timestamp() else null end,
      state_version=state_version+1,updated_by=auth.uid(),updated_at=clock_timestamp()
  where fixture_id=p_fixture_id returning * into s;
  update public.rtl_senior_fixtures
  set status=case when next_period='half_time' then 'half_time' when next_status='completed' then 'completed' else 'live' end,
      updated_at=clock_timestamp() where id=p_fixture_id;
  return s;
end;
$$;

-- Team-sheet approval initialises active state from the starting XI.
create or replace function public.rtl_senior_review_team_sheet(
  p_team_sheet_id uuid,p_decision text,p_note text default null,p_publish boolean default false
) returns public.rtl_senior_team_sheets
language plpgsql security definer set search_path = ''
as $$
declare s public.rtl_senior_team_sheets%rowtype;
declare ns integer; declare nc integer; declare ng integer;
begin
  select * into s from public.rtl_senior_team_sheets where id=p_team_sheet_id for update;
  if not found then raise exception 'Team sheet not found.'; end if;
  perform 1 from public.rtl_senior_fixtures where id=s.fixture_id for update;
  if not public.rtl_senior_can_manage_fixture(s.fixture_id) then raise exception 'Not authorised to review this team sheet.'; end if;
  if p_decision not in ('approved','rejected','rectification_requested') then raise exception 'Invalid review decision.'; end if;
  if p_decision<>'approved' and nullif(trim(coalesce(p_note,'')),'') is null then raise exception 'A review note is required.'; end if;
  if p_decision='approved' then
    select count(*) filter(where is_starting),count(*) filter(where is_captain),count(*) filter(where is_goalkeeper)
      into ns,nc,ng from public.rtl_senior_team_sheet_players where team_sheet_id=p_team_sheet_id;
    if ns<>11 or nc<>1 or ng<>1 then raise exception 'Sheet requires 11 starters, one captain and one goalkeeper.'; end if;
    if exists(
      select 1 from public.rtl_senior_team_sheet_players a
      join public.rtl_senior_team_sheets sa on sa.id=a.team_sheet_id
      join public.rtl_senior_team_sheet_players b on b.player_id=a.player_id and b.team_sheet_id<>a.team_sheet_id
      join public.rtl_senior_team_sheets sb on sb.id=b.team_sheet_id and sb.fixture_id=sa.fixture_id
      where a.team_sheet_id=p_team_sheet_id
    ) then raise exception 'A player appears in both team sheets.'; end if;
    update public.rtl_senior_team_sheet_players set is_active=is_starting,
      entered_at_seconds=case when is_starting then 0 else null end,left_at_seconds=null
      where team_sheet_id=p_team_sheet_id;
  end if;
  update public.rtl_senior_team_sheets
  set review_status=p_decision,is_public=(p_decision='approved' and p_publish),
    reviewed_by=auth.uid(),reviewed_at=clock_timestamp(),review_note=p_note,updated_at=clock_timestamp()
  where id=p_team_sheet_id returning * into s;
  return s;
end;
$$;

-- Transactional substitution. Both players must belong to the approved sheet.
-- Outgoing must be active. Incoming must be an inactive selected substitute.
create or replace function public.rtl_senior_record_substitution(
  p_fixture_id uuid,p_club_id uuid,p_player_off uuid,p_player_on uuid,
  p_client_event_id uuid,p_minute integer,p_added_time integer default 0,
  p_window_number integer default 1
) returns public.rtl_senior_match_substitutions
language plpgsql security definer set search_path = ''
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
declare window_limit integer;
declare extra_subs integer;
declare is_extra boolean;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then raise exception 'Not authorised for this fixture.'; end if;
  if p_client_event_id is null or p_player_off=p_player_on then raise exception 'Invalid substitution request.'; end if;
  select * into f from public.rtl_senior_fixtures where id=p_fixture_id for update;
  select * into st from public.rtl_senior_match_states where fixture_id=p_fixture_id for update;
  if st.period_code not in ('first_half','second_half','extra_time_first_half','extra_time_second_half') then raise exception 'Substitutions require a running match period.'; end if;
  if p_club_id not in (f.home_club_id,f.away_club_id) then raise exception 'Club is not a fixture participant.'; end if;
  select id into sid from public.rtl_senior_team_sheets where fixture_id=p_fixture_id and club_id=p_club_id and review_status='approved' for update;
  if sid is null then raise exception 'Approved team sheet not found.'; end if;
  if exists(select 1 from public.rtl_senior_match_substitutions where fixture_id=p_fixture_id and client_event_id=p_client_event_id) then
    select * into result_row from public.rtl_senior_match_substitutions where fixture_id=p_fixture_id and client_event_id=p_client_event_id;
    return result_row;
  end if;
  select * into off_row from public.rtl_senior_team_sheet_players where team_sheet_id=sid and player_id=p_player_off for update;
  select * into on_row from public.rtl_senior_team_sheet_players where team_sheet_id=sid and player_id=p_player_on for update;
  if off_row.id is null or on_row.id is null or not off_row.is_active or on_row.is_active or on_row.is_starting then
    raise exception 'Outgoing player must be active and incoming player must be an unused substitute.';
  end if;
  if exists(select 1 from public.rtl_senior_match_substitutions where fixture_id=p_fixture_id and (player_off_id=p_player_off or player_on_id=p_player_on)) then
    raise exception 'A player in this substitution has already been substituted.';
  end if;
  is_extra:=st.period_code in ('extra_time_first_half','extra_time_second_half');
  if p_minute not between 0 and 150 or coalesce(p_added_time,0) not between 0 and 30 then
    raise exception 'Invalid substitution time.';
  end if;
  if p_window_number is null then raise exception 'Substitution window number is required.'; end if;
  if is_extra then
    window_limit:=st.max_substitution_windows+1;
    if p_window_number<>window_limit then
      raise exception 'Extra-time substitutions must use the extra-time window.';
    end if;
  else
    window_limit:=st.max_substitution_windows;
    if p_window_number<1 or p_window_number>window_limit then
      raise exception 'Invalid regulation-time substitution window.';
    end if;
  end if;
  select count(*),
    count(distinct substitution_window_number) filter(where substitution_window_number<=st.max_substitution_windows),
    count(*) filter(where substitution_window_number=st.max_substitution_windows+1)
    into used_subs,used_windows,extra_subs
    from public.rtl_senior_match_substitutions where fixture_id=p_fixture_id and club_id=p_club_id;
  if used_subs>=st.max_substitutions_per_team+case when is_extra then st.max_extra_time_substitutions else 0 end then
    raise exception 'Team substitution limit reached.';
  end if;
  if is_extra and extra_subs>=st.max_extra_time_substitutions then
    raise exception 'Extra-time substitution allowance reached.';
  end if;
  if not is_extra
     and not exists(select 1 from public.rtl_senior_match_substitutions
       where fixture_id=p_fixture_id and club_id=p_club_id
         and substitution_window_number=p_window_number)
     and used_windows>=st.max_substitution_windows then
    raise exception 'Substitution window limit reached.';
  end if;
  elapsed:=st.elapsed_seconds+case when st.clock_started_at is null then 0 else greatest(0,floor(extract(epoch from(clock_timestamp()-st.clock_started_at)))::integer) end;
  update public.rtl_senior_team_sheet_players set is_active=false,left_at_seconds=elapsed where id=off_row.id;
  update public.rtl_senior_team_sheet_players set is_active=true,entered_at_seconds=elapsed where id=on_row.id;
  insert into public.rtl_senior_match_substitutions(fixture_id,club_id,player_off_id,player_on_id,period_code,elapsed_seconds,minute,added_time_minute,client_event_id,recorded_by,substitution_window_number)
  values(p_fixture_id,p_club_id,p_player_off,p_player_on,st.period_code,elapsed,p_minute,coalesce(p_added_time,0),p_client_event_id,auth.uid(),p_window_number)
  returning * into result_row;
  return result_row;
end;
$$;

-- Toss decision. The toss winner chooses first or second. Record it once,
-- before the first kick. No team is hard-coded as first.
create or replace function public.rtl_senior_set_shootout_toss(
  p_fixture_id uuid,p_toss_winner_club_id uuid,p_choice text
) returns public.rtl_senior_match_states
language plpgsql security definer set search_path = ''
as $$
declare f public.rtl_senior_fixtures%rowtype;
declare s public.rtl_senior_match_states%rowtype;
declare first_club uuid;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then
    raise exception 'Not authorised for this fixture.';
  end if;
  if p_choice not in ('kick_first','kick_second') then
    raise exception 'Toss winner must choose kick first or kick second.';
  end if;
  select * into f from public.rtl_senior_fixtures where id=p_fixture_id for update;
  select * into s from public.rtl_senior_match_states where fixture_id=p_fixture_id for update;
  if s.period_code<>'penalties' then raise exception 'Toss must be recorded after the shootout phase starts.'; end if;
  if p_toss_winner_club_id not in (f.home_club_id,f.away_club_id) then
    raise exception 'Toss winner must be one of the two participating clubs.';
  end if;
  if exists(select 1 from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id) then
    raise exception 'Toss cannot change after the first kick.';
  end if;
  if s.shootout_toss_winner_club_id is not null then
    raise exception 'Shootout toss has already been recorded.';
  end if;
  first_club:=case when p_choice='kick_first' then p_toss_winner_club_id
    when p_toss_winner_club_id=f.home_club_id then f.away_club_id else f.home_club_id end;
  update public.rtl_senior_match_states
  set shootout_toss_winner_club_id=p_toss_winner_club_id,
      shootout_toss_choice=p_choice,shootout_first_club_id=first_club,
      state_version=state_version+1,updated_by=auth.uid(),updated_at=clock_timestamp()
  where fixture_id=p_fixture_id returning * into s;
  return s;
end;
$$;

-- Shootout: the toss winner chooses whether to kick first or second. The
-- first club is persisted before any kick. Each side has its own team_kick_number.
-- Teams alternate. Team with more eligible players must nominate a reduced list
-- equal to the smaller eligible squad.
-- After five kicks each, sudden death is decided only after both sides complete
-- the same round. Early clinch is calculated after each kick.
create or replace function public.rtl_senior_record_shootout_kick(
  p_fixture_id uuid,p_club_id uuid,p_player_id uuid,p_result text,p_client_event_id uuid
) returns public.rtl_senior_match_shootout_kicks
language plpgsql security definer set search_path = ''
as $$
declare f public.rtl_senior_fixtures%rowtype;
declare st public.rtl_senior_match_states%rowtype;
declare k public.rtl_senior_match_shootout_kicks%rowtype;
declare last_k public.rtl_senior_match_shootout_kicks%rowtype;
declare starter uuid;
declare expected_club uuid;
declare n_home integer; declare n_away integer;
declare home_taken integer; declare away_taken integer;
declare home_goals integer; declare away_goals integer;
declare team_no integer; declare rnd integer;
declare home_remaining integer; declare away_remaining integer;
declare winner uuid;
begin
  if not public.rtl_senior_can_control_fixture(p_fixture_id) then raise exception 'Not authorised for this fixture.'; end if;
  if p_client_event_id is null or p_result not in ('scored','missed','saved','woodwork') then raise exception 'Invalid kick request.'; end if;
  select * into f from public.rtl_senior_fixtures where id=p_fixture_id for update;
  select * into st from public.rtl_senior_match_states where fixture_id=p_fixture_id for update;
  if st.period_code<>'penalties' then raise exception 'Fixture is not in penalty shootout.'; end if;
  select * into k from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id and client_event_id=p_client_event_id;
  if found then return k; end if;
  if p_club_id not in (f.home_club_id,f.away_club_id) then raise exception 'Kicking club is not a fixture participant.'; end if;
  select * into last_k from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id order by sequence_number desc limit 1;
  starter:=st.shootout_first_club_id;
  if starter is null then raise exception 'Record the toss and first-kicking team before the first kick.'; end if;
  expected_club:=case when last_k.id is null then starter when last_k.club_id=f.home_club_id then f.away_club_id else f.home_club_id end;
  if p_club_id<>expected_club then raise exception 'Wrong team. Shootout order must alternate, home team starts.'; end if;
  select count(*) into n_home from public.rtl_senior_team_sheet_players x join public.rtl_senior_team_sheets s on s.id=x.team_sheet_id
    where s.fixture_id=p_fixture_id and s.club_id=f.home_club_id and s.review_status='approved'
      and x.is_active;
  select count(*) into n_away from public.rtl_senior_team_sheet_players x join public.rtl_senior_team_sheets s on s.id=x.team_sheet_id
    where s.fixture_id=p_fixture_id and s.club_id=f.away_club_id and s.review_status='approved'
      and x.is_active;
  if n_home=0 or n_away=0 then raise exception 'Both teams require eligible kickers.'; end if;
  if n_home<>n_away then raise exception 'Teams must confirm equal eligible kicker lists before the shootout starts.'; end if;
  if not exists(select 1 from public.rtl_senior_team_sheet_players x join public.rtl_senior_team_sheets s on s.id=x.team_sheet_id
    where s.fixture_id=p_fixture_id and s.club_id=p_club_id and s.review_status='approved'
      and x.player_id=p_player_id and x.is_active) then
    raise exception 'Kicker is not in the eligible approved squad.';
  end if;
  select count(*)+1 into team_no from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id and club_id=p_club_id;
  rnd:=team_no;
  if exists(select 1 from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id and club_id=p_club_id and team_kick_number=team_no) then
    raise exception 'Player order or kick number already used.';
  end if;
  if exists(select 1 from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id and club_id=p_club_id and player_id=p_player_id) then
    if (select count(*) from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id and club_id=p_club_id)<n_home then
      raise exception 'Every eligible player must kick once before any player repeats.';
    end if;
  end if;
  insert into public.rtl_senior_match_shootout_kicks(fixture_id,sequence_number,round_number,club_id,player_id,result,client_event_id,recorded_by,team_kick_number,shootout_starter_club_id,is_sudden_death)
  values(p_fixture_id,coalesce(last_k.sequence_number,0)+1,rnd,p_club_id,p_player_id,p_result,p_client_event_id,auth.uid(),team_no,starter,team_no>5)
  returning * into k;
  select count(*) filter(where club_id=f.home_club_id),count(*) filter(where club_id=f.away_club_id),
    count(*) filter(where club_id=f.home_club_id and result='scored'),count(*) filter(where club_id=f.away_club_id and result='scored')
    into home_taken,away_taken,home_goals,away_goals from public.rtl_senior_match_shootout_kicks where fixture_id=p_fixture_id;
  if home_taken>=5 and away_taken>=5 then
    if home_taken=away_taken and home_goals<>away_goals then winner:=case when home_goals>away_goals then f.home_club_id else f.away_club_id end; end if;
  else
    home_remaining:=greatest(0,5-home_taken);
    away_remaining:=greatest(0,5-away_taken);
    if home_goals>away_goals+away_remaining then winner:=f.home_club_id;
    elsif away_goals>home_goals+home_remaining then winner:=f.away_club_id;
    end if;
  end if;
  if winner is not null then
    update public.rtl_senior_match_states set shootout_home_score=home_goals,shootout_away_score=away_goals,
      shootout_winner_club_id=winner,state_version=state_version+1,updated_at=clock_timestamp()
      where fixture_id=p_fixture_id;
  else
    update public.rtl_senior_match_states set shootout_home_score=home_goals,shootout_away_score=away_goals,
      state_version=state_version+1,updated_at=clock_timestamp() where fixture_id=p_fixture_id;
  end if;
  return k;
end;
$$;

revoke all on function public.rtl_senior_set_shootout_toss(uuid,uuid,text) from public,anon;
grant execute on function public.rtl_senior_set_shootout_toss(uuid,uuid,text) to authenticated;
revoke all on function public.rtl_senior_resume_match(uuid,bigint) from public,anon;
revoke all on function public.rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer,integer) from public,anon;
grant execute on function public.rtl_senior_resume_match(uuid,bigint) to authenticated;
grant execute on function public.rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer,integer) to authenticated;
revoke all on function public.rtl_senior_record_shootout_kick(uuid,uuid,uuid,text,uuid) from public,anon;
grant execute on function public.rtl_senior_record_shootout_kick(uuid,uuid,uuid,text,uuid) to authenticated;

-- Explicitly limit all privileged match RPCs to authenticated callers.
revoke all on function public.rtl_senior_resume_match(uuid,bigint) from public, anon;
revoke all on function public.rtl_senior_transition_match(uuid,text,bigint) from public, anon;
revoke all on function public.rtl_senior_review_team_sheet(uuid,text,text,boolean) from public, anon;
revoke all on function public.rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer,integer) from public, anon;
revoke all on function public.rtl_senior_set_shootout_toss(uuid,uuid,text) from public, anon;
revoke all on function public.rtl_senior_record_shootout_kick(uuid,uuid,uuid,text,uuid) from public, anon;
grant execute on function public.rtl_senior_resume_match(uuid,bigint) to authenticated;
grant execute on function public.rtl_senior_transition_match(uuid,text,bigint) to authenticated;
grant execute on function public.rtl_senior_review_team_sheet(uuid,text,text,boolean) to authenticated;
grant execute on function public.rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer,integer) to authenticated;
grant execute on function public.rtl_senior_set_shootout_toss(uuid,uuid,text) to authenticated;
grant execute on function public.rtl_senior_record_shootout_kick(uuid,uuid,uuid,text,uuid) to authenticated;

commit;

-- Mandatory QA cases before any deployment:
-- pause/resume each of four running periods; stale version; clock freeze/resume.
-- XI active initialisation; valid substitution; duplicate retry; inactive outgoing;
-- already-used incoming; double substitution; cross-club player; concurrency.
-- Shootout toss: each club wins toss in separate tests; kick-first and kick-second choices; reject repeat/change after first kick; no default first club.
-- Shootout: alternation from toss-selected first club; equal eligible lists; reject unequal lists;
-- all players kick once before repeats; exclude substituted-off players;
-- normal-time early clinch; sudden death paired-round winner; tie remains open.
-- IMPORTANT: toss winner is entered by the authorised match official/organiser after the physical toss. The database does not generate a random toss result.
-- IMPORTANT: review required. This draft assumes all players in the approved sheet
-- are eligible kickers except those substituted off. It does not implement the
-- IFAB reduction-to-equate procedure. It instead rejects unequal eligible counts.
-- It also requires a client/UI step to persist and display the shootout starting
-- club consistently. A production-grade review must test all edge cases.
