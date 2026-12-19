-- RTL Batch 47: configurable group qualification rules and bracket planning.
-- REVIEW DRAFT ONLY. No execution on either Supabase project.
begin;

create table if not exists public.rtl_knockout_qualification_rules (
  id uuid primary key default gen_random_uuid(),
  competition_age_category_id uuid not null references public.rtl_competition_age_categories(id) on delete cascade,
  qualifiers_per_group integer not null check (qualifiers_per_group between 1 and 5),
  best_third_place_qualifiers integer not null default 0 check (best_third_place_qualifiers between 0 and 16),
  tiebreak_order text[] not null default array['points','goal_difference','goals_for','head_to_head','fair_play','draw'],
  third_place_match_required boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (competition_age_category_id)
);


-- Batch 58: database-level access control for qualification rules.
-- The table is new and does not exist in the inspected staging database.
-- Main Admin and RTL Staff have global access. League Organisers are scoped
-- to competitions whose owner_organization_id matches their approved,
-- active staff assignment. No DELETE policy is provided.
alter table public.rtl_knockout_qualification_rules enable row level security;

revoke all on table public.rtl_knockout_qualification_rules from anon, authenticated;
grant select, insert, update on table public.rtl_knockout_qualification_rules to authenticated;

drop policy if exists rtl_knockout_rules_read_scope on public.rtl_knockout_qualification_rules;
create policy rtl_knockout_rules_read_scope
on public.rtl_knockout_qualification_rules
for select to authenticated
using (
  public.rtl_is_competition_manager()
  or exists (
    select 1
    from public.rtl_competition_age_categories cac
    join public.rtl_competitions c on c.id = cac.competition_id
    where cac.id = rtl_knockout_qualification_rules.competition_age_category_id
      and public.rtl_is_league_organiser_for_organization(c.owner_organization_id)
  )
);

drop policy if exists rtl_knockout_rules_insert_scope on public.rtl_knockout_qualification_rules;
create policy rtl_knockout_rules_insert_scope
on public.rtl_knockout_qualification_rules
for insert to authenticated
with check (
  public.rtl_is_competition_manager()
  or exists (
    select 1
    from public.rtl_competition_age_categories cac
    join public.rtl_competitions c on c.id = cac.competition_id
    where cac.id = rtl_knockout_qualification_rules.competition_age_category_id
      and public.rtl_is_league_organiser_for_organization(c.owner_organization_id)
  )
);

drop policy if exists rtl_knockout_rules_update_scope on public.rtl_knockout_qualification_rules;
create policy rtl_knockout_rules_update_scope
on public.rtl_knockout_qualification_rules
for update to authenticated
using (
  public.rtl_is_competition_manager()
  or exists (
    select 1
    from public.rtl_competition_age_categories cac
    join public.rtl_competitions c on c.id = cac.competition_id
    where cac.id = rtl_knockout_qualification_rules.competition_age_category_id
      and public.rtl_is_league_organiser_for_organization(c.owner_organization_id)
  )
)
with check (
  public.rtl_is_competition_manager()
  or exists (
    select 1
    from public.rtl_competition_age_categories cac
    join public.rtl_competitions c on c.id = cac.competition_id
    where cac.id = rtl_knockout_qualification_rules.competition_age_category_id
      and public.rtl_is_league_organiser_for_organization(c.owner_organization_id)
  )
);

-- Explicit validation only. Fixture generation is intentionally not attempted here:
-- the current app has no adopted policy for 6/8/16-team bracket mapping or best-third ranking.
create or replace function public.rtl_validate_knockout_qualification_rule(p_competition_age_category_id uuid)
returns table(active_group_count integer, active_team_count integer, qualifiers_per_group integer,
              best_third_place_qualifiers integer, total_qualifiers integer, supported_bracket boolean)
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
declare
  v_rule public.rtl_knockout_qualification_rules%rowtype;
  v_groups integer;
  v_teams integer;
  v_total integer;
begin
  select * into v_rule
    from public.rtl_knockout_qualification_rules r
   where r.competition_age_category_id=p_competition_age_category_id
     and r.is_active=true;
  if not found then raise exception 'Configure an active qualification rule first'; end if;

  select count(*) into v_groups
    from public.rtl_competition_groups g
   where g.competition_age_category_id=p_competition_age_category_id and g.is_active=true;
  if v_groups < 2 then raise exception 'At least two active groups are required'; end if;

  select count(*) into v_teams
    from public.rtl_teams t
   where t.competition_age_category_id=p_competition_age_category_id
     and coalesce(t.is_active,true)=true
     and nullif(trim(t.group_name),'') is not null;

  if v_teams < v_groups * v_rule.qualifiers_per_group then
    raise exception 'There are not enough active grouped teams for the configured qualification places';
  end if;

  v_total := v_groups*v_rule.qualifiers_per_group+v_rule.best_third_place_qualifiers;
  if v_total > v_teams then raise exception 'Configured qualification places exceed the active team count'; end if;

  return query select v_groups,v_teams,v_rule.qualifiers_per_group,
    v_rule.best_third_place_qualifiers,v_total,(v_total in (4,8,16));
end;
$function$;

-- Inspection query for Main Admin review. No bracket fixtures are inserted.
select r.competition_age_category_id,r.qualifiers_per_group,r.best_third_place_qualifiers,
       r.tiebreak_order,r.third_place_match_required,
       count(distinct g.id) filter (where g.is_active) as active_groups
from public.rtl_knockout_qualification_rules r
left join public.rtl_competition_groups g on g.competition_age_category_id=r.competition_age_category_id
where r.is_active=true
group by r.competition_age_category_id,r.qualifiers_per_group,r.best_third_place_qualifiers,
         r.tiebreak_order,r.third_place_match_required;

-- Batch 59: remove TRUNCATE from API roles on existing tournament tables.
-- TRUNCATE bypasses row-level security and is not required by the web client.
revoke truncate on table
  public.rtl_competition_age_categories,
  public.rtl_competition_groups,
  public.rtl_competition_results
from anon, authenticated;



-- Batch 60: rtl_app public match-data visibility hardening.
-- Review draft only. Do not apply until rtl_app is confirmed as the active
-- match architecture and the public publication contract is approved.
-- Public reads are limited to fixtures marked published. This does not
-- change authenticated role writes, which need a separate role mapping audit.

drop policy if exists "Public view match events" on rtl_app.match_events;
drop policy if exists "Authenticated users view match events" on rtl_app.match_events;
create policy "Public view published fixture match events"
on rtl_app.match_events for select to anon, authenticated
using (exists (
  select 1 from rtl_app.fixtures f
  where f.id = match_events.fixture_id
    and f.publication_status = 'published'
));

drop policy if exists "Public can view match lineups" on rtl_app.match_lineups;
drop policy if exists "Authenticated users view lineups" on rtl_app.match_lineups;
create policy "Public can view lineups for published fixtures"
on rtl_app.match_lineups for select to anon, authenticated
using (exists (
  select 1 from rtl_app.fixtures f
  where f.id = match_lineups.fixture_id
    and f.publication_status = 'published'
));

drop policy if exists "Public view substitutions" on rtl_app.match_substitutions;
drop policy if exists "Authenticated users view substitutions" on rtl_app.match_substitutions;
create policy "Public view substitutions for published fixtures"
on rtl_app.match_substitutions for select to anon, authenticated
using (exists (
  select 1 from rtl_app.fixtures f
  where f.id = match_substitutions.fixture_id
    and f.publication_status = 'published'
));

drop policy if exists "Public view shootout kicks" on rtl_app.match_shootout_kicks;
create policy "Public view shootout kicks for published fixtures"
on rtl_app.match_shootout_kicks for select to anon, authenticated
using (exists (
  select 1 from rtl_app.fixtures f
  where f.id = match_shootout_kicks.fixture_id
    and f.publication_status = 'published'
));


rollback;
