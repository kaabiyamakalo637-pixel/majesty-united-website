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

rollback;
