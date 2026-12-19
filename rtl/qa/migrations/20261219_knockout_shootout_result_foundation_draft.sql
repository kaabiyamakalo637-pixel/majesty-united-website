-- RTL Batch 46: knockout shootout result foundation (REVIEW DRAFT ONLY)
-- No statements in this file have been executed on either Supabase project.
-- Apply only after isolated-database review and role-based QA.

begin;

alter table public.rtl_fixtures
  add column if not exists shootout_home_score integer,
  add column if not exists shootout_away_score integer,
  add column if not exists shootout_winner_team_id uuid;

alter table public.rtl_fixtures
  drop constraint if exists rtl_fixtures_shootout_scores_nonnegative;

alter table public.rtl_fixtures
  add constraint rtl_fixtures_shootout_scores_nonnegative
  check (
    (shootout_home_score is null or shootout_home_score >= 0)
    and (shootout_away_score is null or shootout_away_score >= 0)
  );

alter table public.rtl_fixtures
  drop constraint if exists rtl_fixtures_shootout_winner_participant;

alter table public.rtl_fixtures
  add constraint rtl_fixtures_shootout_winner_participant
  check (
    shootout_winner_team_id is null
    or shootout_winner_team_id = home_team_id
    or shootout_winner_team_id = away_team_id
  );

create or replace function public.rtl_validate_knockout_shootout_result()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $function$
begin
  if new.shootout_winner_team_id is null then
    if new.shootout_home_score is not null or new.shootout_away_score is not null then
      raise exception 'Both shootout scores and a shootout winner must be recorded together.'
        using errcode = '23514';
    end if;
    return new;
  end if;

  if new.status <> 'full_time' then
    raise exception 'A shootout result is valid only after the fixture is full time.'
      using errcode = '23514';
  end if;

  if new.home_score <> new.away_score then
    raise exception 'A shootout winner is only valid when the match score is level after extra time.'
      using errcode = '23514';
  end if;

  if new.shootout_home_score is null or new.shootout_away_score is null
     or new.shootout_home_score = new.shootout_away_score then
    raise exception 'A decisive shootout score is required.'
      using errcode = '23514';
  end if;

  if (new.shootout_home_score > new.shootout_away_score
      and new.shootout_winner_team_id <> new.home_team_id)
     or (new.shootout_away_score > new.shootout_home_score
      and new.shootout_winner_team_id <> new.away_team_id) then
    raise exception 'The shootout winner does not match the recorded shootout score.'
      using errcode = '23514';
  end if;

  return new;
end;
$function$;

drop trigger if exists rtl_fixtures_validate_knockout_shootout_result on public.rtl_fixtures;
create trigger rtl_fixtures_validate_knockout_shootout_result
before insert or update of status, home_score, away_score,
  shootout_home_score, shootout_away_score, shootout_winner_team_id
on public.rtl_fixtures
for each row execute function public.rtl_validate_knockout_shootout_result();

-- Review-only inspection of fixtures with shootout fields after a future isolated test.
select id, competition_id, round_label, status,
       home_score, away_score,
       shootout_home_score, shootout_away_score, shootout_winner_team_id
from public.rtl_fixtures
where lower(coalesce(round_label,'')) in ('final','semi-final 1','semi-final 2','third-place match')
order by created_at desc;


-- Replace finalization only after the shootout columns above exist.
-- This preserves the existing exact round labels and Main Admin authorization.
create or replace function public.rtl_finalize_competition(p_competition_id uuid)
returns public.rtl_competition_results
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
  v_final public.rtl_fixtures%rowtype;
  v_third public.rtl_fixtures%rowtype;
  v_result public.rtl_competition_results%rowtype;
  v_semi1 public.rtl_fixtures%rowtype;
  v_semi2 public.rtl_fixtures%rowtype;
  v_winner1 uuid;
  v_winner2 uuid;
  v_loser1 uuid;
  v_loser2 uuid;
  v_champion uuid;
  v_runner_up uuid;
  v_third_place uuid;
  v_fourth_place uuid;
  v_champion_score integer;
  v_runner_up_score integer;
  v_third_score integer;
  v_fourth_score integer;
  v_count integer;
begin
  if not public.rtl_is_main_admin() then
    raise exception 'Only the RTL Main Admin may finalize a competition' using errcode = '42501';
  end if;

  if not exists (select 1 from public.rtl_competitions c where c.id=p_competition_id) then
    raise exception 'Competition not found';
  end if;

  select count(*) into v_count from public.rtl_fixtures
   where competition_id=p_competition_id and lower(trim(coalesce(round_label,'')))='semi-final 1'
     and status <> 'cancelled';
  if v_count <> 1 then raise exception 'Exactly one active Semi-final 1 fixture is required'; end if;
  select count(*) into v_count from public.rtl_fixtures
   where competition_id=p_competition_id and lower(trim(coalesce(round_label,'')))='semi-final 2'
     and status <> 'cancelled';
  if v_count <> 1 then raise exception 'Exactly one active Semi-final 2 fixture is required'; end if;
  select count(*) into v_count from public.rtl_fixtures
   where competition_id=p_competition_id and lower(trim(coalesce(round_label,'')))='final'
     and status <> 'cancelled';
  if v_count <> 1 then raise exception 'Exactly one active Final fixture is required'; end if;
  select count(*) into v_count from public.rtl_fixtures
   where competition_id=p_competition_id and lower(trim(coalesce(round_label,'')))='third-place match'
     and status <> 'cancelled';
  if v_count > 1 then raise exception 'Only one active third-place fixture is permitted'; end if;

  select * into strict v_semi1 from public.rtl_fixtures
   where competition_id=p_competition_id and lower(trim(coalesce(round_label,'')))='semi-final 1'
     and status <> 'cancelled';
  select * into strict v_semi2 from public.rtl_fixtures
   where competition_id=p_competition_id and lower(trim(coalesce(round_label,'')))='semi-final 2'
     and status <> 'cancelled';
  select * into strict v_final from public.rtl_fixtures
   where competition_id=p_competition_id and lower(trim(coalesce(round_label,'')))='final'
     and status <> 'cancelled';
  select * into v_third from public.rtl_fixtures
   where competition_id=p_competition_id and lower(trim(coalesce(round_label,'')))='third-place match'
     and status <> 'cancelled';

  if v_semi1.status <> 'full_time' or v_semi2.status <> 'full_time' then
    raise exception 'Both semi-finals must be completed';
  end if;
  if v_semi1.home_score=v_semi1.away_score and v_semi1.shootout_winner_team_id is null then
    raise exception 'Semi-final 1 is level and has no recorded shootout winner';
  end if;
  if v_semi2.home_score=v_semi2.away_score and v_semi2.shootout_winner_team_id is null then
    raise exception 'Semi-final 2 is level and has no recorded shootout winner';
  end if;

  v_winner1 := case
    when v_semi1.home_score > v_semi1.away_score then v_semi1.home_team_id
    when v_semi1.away_score > v_semi1.home_score then v_semi1.away_team_id
    else v_semi1.shootout_winner_team_id end;
  v_loser1 := case when v_winner1=v_semi1.home_team_id then v_semi1.away_team_id else v_semi1.home_team_id end;
  v_winner2 := case
    when v_semi2.home_score > v_semi2.away_score then v_semi2.home_team_id
    when v_semi2.away_score > v_semi2.home_score then v_semi2.away_team_id
    else v_semi2.shootout_winner_team_id end;
  v_loser2 := case when v_winner2=v_semi2.home_team_id then v_semi2.away_team_id else v_semi2.home_team_id end;

  if v_final.status <> 'full_time' then raise exception 'The final must be completed'; end if;
  if v_final.home_score=v_final.away_score and v_final.shootout_winner_team_id is null then
    raise exception 'The final is level and has no recorded shootout winner';
  end if;
  if not ((v_final.home_team_id=v_winner1 and v_final.away_team_id=v_winner2)
       or (v_final.home_team_id=v_winner2 and v_final.away_team_id=v_winner1)) then
    raise exception 'Final participants do not match the semi-final winners';
  end if;

  v_champion := case
    when v_final.home_score > v_final.away_score then v_final.home_team_id
    when v_final.away_score > v_final.home_score then v_final.away_team_id
    else v_final.shootout_winner_team_id end;
  v_runner_up := case when v_champion=v_final.home_team_id then v_final.away_team_id else v_final.home_team_id end;
  v_champion_score := case when v_champion=v_final.home_team_id then v_final.home_score else v_final.away_score end;
  v_runner_up_score := case when v_runner_up=v_final.home_team_id then v_final.home_score else v_final.away_score end;

  if v_third.id is not null then
    if v_third.status <> 'full_time' then raise exception 'The third-place match must be completed'; end if;
    if v_third.home_score=v_third.away_score and v_third.shootout_winner_team_id is null then
      raise exception 'The third-place match is level and has no recorded shootout winner';
    end if;
    if not ((v_third.home_team_id=v_loser1 and v_third.away_team_id=v_loser2)
         or (v_third.home_team_id=v_loser2 and v_third.away_team_id=v_loser1)) then
      raise exception 'Third-place participants do not match the semi-final losers';
    end if;
    v_third_place := case
      when v_third.home_score > v_third.away_score then v_third.home_team_id
      when v_third.away_score > v_third.home_score then v_third.away_team_id
      else v_third.shootout_winner_team_id end;
    v_fourth_place := case when v_third_place=v_third.home_team_id then v_third.away_team_id else v_third.home_team_id end;
    v_third_score := case when v_third_place=v_third.home_team_id then v_third.home_score else v_third.away_score end;
    v_fourth_score := case when v_fourth_place=v_third.home_team_id then v_third.home_score else v_third.away_score end;
  else
    v_third_place := null; v_fourth_place := null;
    v_third_score := null; v_fourth_score := null;
  end if;

  insert into public.rtl_competition_results (
    competition_id,champion_team_id,runner_up_team_id,third_place_team_id,fourth_place_team_id,
    final_fixture_id,third_place_fixture_id,champion_score,runner_up_score,third_place_score,fourth_place_score,
    completion_status,completed_at,recorded_by,updated_at
  ) values (
    p_competition_id,v_champion,v_runner_up,v_third_place,v_fourth_place,
    v_final.id,v_third.id,v_champion_score,v_runner_up_score,v_third_score,v_fourth_score,
    'completed',now(),auth.uid(),now()
  )
  on conflict (competition_id) do update set
    champion_team_id=excluded.champion_team_id,
    runner_up_team_id=excluded.runner_up_team_id,
    third_place_team_id=excluded.third_place_team_id,
    fourth_place_team_id=excluded.fourth_place_team_id,
    final_fixture_id=excluded.final_fixture_id,
    third_place_fixture_id=excluded.third_place_fixture_id,
    champion_score=excluded.champion_score,
    runner_up_score=excluded.runner_up_score,
    third_place_score=excluded.third_place_score,
    fourth_place_score=excluded.fourth_place_score,
    completion_status='completed',
    completed_at=now(),
    recorded_by=auth.uid(),
    updated_at=now()
  returning * into v_result;

  return v_result;
end;
$function$;

rollback;
