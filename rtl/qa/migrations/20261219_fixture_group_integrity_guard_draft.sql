-- RTL Batch 45: youth fixture integrity guard (REVIEW DRAFT ONLY)
-- Target: newer staging project rmftoabjghnhqmueyvos.
-- Do not execute until reviewed and tested against an isolated QA database.
-- This draft does not change either Supabase project.

begin;

create or replace function public.rtl_validate_youth_fixture_teams()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $function$
declare
  v_home public.rtl_teams%rowtype;
  v_away public.rtl_teams%rowtype;
  v_home_link public.rtl_competition_age_categories%rowtype;
  v_away_link public.rtl_competition_age_categories%rowtype;
begin
  if new.home_team_id is null or new.away_team_id is null
     or new.home_team_id = new.away_team_id then
    raise exception 'A fixture requires two different teams.'
      using errcode = '22023';
  end if;

  select * into v_home
  from public.rtl_teams
  where id = new.home_team_id
  for key share;

  select * into v_away
  from public.rtl_teams
  where id = new.away_team_id
  for key share;

  if not found or v_home.id is null or v_away.id is null then
    raise exception 'Both fixture teams must exist.'
      using errcode = '23503';
  end if;

  if v_home.competition_id is distinct from new.competition_id
     or v_away.competition_id is distinct from new.competition_id then
    raise exception 'Both fixture teams must belong to the fixture competition.'
      using errcode = '23514';
  end if;

  if coalesce(v_home.is_active, true) is false
     or coalesce(v_away.is_active, true) is false then
    raise exception 'Inactive teams cannot be scheduled.'
      using errcode = '23514';
  end if;

  if v_home.competition_age_category_id is distinct from v_away.competition_age_category_id then
    raise exception 'Fixture teams must belong to the same competition age category.'
      using errcode = '23514';
  end if;

  if v_home.competition_age_category_id is not null then
    select * into v_home_link
    from public.rtl_competition_age_categories
    where id = v_home.competition_age_category_id
      and competition_id = new.competition_id
      and is_active = true;

    if not found then
      raise exception 'The teams age category is not active in this competition.'
        using errcode = '23514';
    end if;

    if v_home_link.competition_format in ('group_stage', 'group_stage_knockout') then
      if nullif(btrim(coalesce(v_home.group_name, '')), '') is null
         or btrim(v_home.group_name) is distinct from btrim(v_away.group_name) then
        raise exception 'Group-stage fixtures must pair teams assigned to the same group.'
          using errcode = '23514';
      end if;

      if not exists (
        select 1
        from public.rtl_competition_groups g
        where g.competition_age_category_id = v_home.competition_age_category_id
          and g.group_label = btrim(v_home.group_name)
          and g.is_active = true
      ) then
        raise exception 'The teams group is not active in this age category.'
          using errcode = '23514';
      end if;
    end if;
  end if;

  return new;
end;
$function$;

drop trigger if exists rtl_fixtures_validate_youth_teams on public.rtl_fixtures;
create trigger rtl_fixtures_validate_youth_teams
before insert or update of competition_id, home_team_id, away_team_id
on public.rtl_fixtures
for each row execute function public.rtl_validate_youth_fixture_teams();

-- Duplicate-pair preflight. Review returned rows before considering a unique index.
select
  competition_id,
  least(home_team_id, away_team_id) as team_low,
  greatest(home_team_id, away_team_id) as team_high,
  lower(btrim(coalesce(round_label, ''))) as normalized_round,
  count(*) as duplicate_count,
  array_agg(id order by created_at) as fixture_ids
from public.rtl_fixtures
where status not in ('cancelled', 'postponed')
group by competition_id,
  least(home_team_id, away_team_id),
  greatest(home_team_id, away_team_id),
  lower(btrim(coalesce(round_label, '')))
having count(*) > 1
order by duplicate_count desc;

-- Intentionally no unique index in this draft.
-- Existing competitions may use the same pair in different legs/rounds.
-- Index design requires an explicit round/leg identity decision.

rollback;
