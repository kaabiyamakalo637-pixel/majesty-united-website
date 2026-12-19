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



-- Batch 62 review-only draft: atomic, idempotent youth match event recording.
-- SECURITY INVOKER preserves the caller's existing RLS permissions.
alter table public.rtl_match_events
  add column if not exists client_event_id uuid;
alter table public.rtl_match_events add column if not exists event_second integer not null default 0;

create unique index if not exists rtl_match_events_client_event_id_uidx
  on public.rtl_match_events(client_event_id)
  where client_event_id is not null;

create or replace function public.rtl_record_match_event_atomic(
  p_client_event_id uuid,
  p_fixture_id uuid,
  p_event_type text,
  p_team_id uuid,
  p_player_id uuid default null,
  p_related_player_id uuid default null,
  p_minute integer default 0,
  p_added_minute integer default 0,
  p_notes text default null,
  p_event_second integer default 0
)
returns jsonb
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
declare
  v_fixture public.rtl_fixtures%rowtype;
  v_event public.rtl_match_events%rowtype;
  v_scoring_team uuid;
begin
  if p_client_event_id is null then
    raise exception 'An event idempotency key is required.';
  end if;
  if p_minute is null or p_minute < 0 or p_minute > 150
     or p_added_minute is null or p_added_minute < 0 or p_added_minute > 30
     or p_event_second is null or p_event_second < 0 or p_event_second > 59 then
    raise exception 'Invalid match event time.';
  end if;
  if p_event_type not in ('goal','own_goal','penalty_scored','penalty_missed','penalty_saved','yellow_card','red_card','substitution') then
    raise exception 'Unsupported match event type.';
  end if;

  select * into v_fixture
  from public.rtl_fixtures
  where id = p_fixture_id
  for update;

  if not found then
    raise exception 'Fixture does not exist.';
  end if;

  if p_team_id is null or p_team_id not in (v_fixture.home_team_id,v_fixture.away_team_id) then
    raise exception 'The event team must be one of the fixture teams.';
  end if;
  if p_player_id is null then
    raise exception 'A player is required for this match event.';
  end if;
  if not exists (
    select 1 from public.rtl_matchday_selections s
    where s.fixture_id=p_fixture_id and s.team_id=p_team_id and s.player_id=p_player_id
  ) then
    raise exception 'The selected player is not registered on this team sheet.';
  end if;
  if p_event_type='goal' and p_related_player_id is not null then
    if p_related_player_id=p_player_id then
      raise exception 'The goalscorer and assister must be different players.';
    end if;
    if not exists (
      select 1 from public.rtl_matchday_selections s
      where s.fixture_id=p_fixture_id and s.team_id=p_team_id and s.player_id=p_related_player_id
    ) then
      raise exception 'The assister must be listed for the scoring team.';
    end if;
  elsif p_event_type='substitution' then
    if p_related_player_id is null or p_related_player_id=p_player_id then
      raise exception 'A substitution requires two different players.';
    end if;
    if not exists (
      select 1 from public.rtl_matchday_selections s
      where s.fixture_id=p_fixture_id and s.team_id=p_team_id and s.player_id=p_related_player_id
    ) then
      raise exception 'The substituted player must be listed for the same team.';
    end if;
    if coalesce((
      select case
        when last_sub.player_id=s.player_id then true
        when last_sub.related_player_id=s.player_id then false
        else s.selection_type='starting_xi'
      end
      from public.rtl_matchday_selections s
      left join lateral (
        select e.player_id,e.related_player_id
        from public.rtl_match_events e
        where e.fixture_id=p_fixture_id and e.team_id=p_team_id
          and e.event_type='substitution'
          and (e.player_id=s.player_id or e.related_player_id=s.player_id)
        order by e.minute desc,e.added_minute desc,e.event_second desc,e.created_at desc
        limit 1
      ) last_sub on true
      where s.fixture_id=p_fixture_id and s.team_id=p_team_id and s.player_id=p_player_id
    ),false) then
      raise exception 'The player coming on is already on the pitch.';
    end if;
    if not coalesce((
      select case
        when last_sub.player_id=s.player_id then true
        when last_sub.related_player_id=s.player_id then false
        else s.selection_type='starting_xi'
      end
      from public.rtl_matchday_selections s
      left join lateral (
        select e.player_id,e.related_player_id
        from public.rtl_match_events e
        where e.fixture_id=p_fixture_id and e.team_id=p_team_id
          and e.event_type='substitution'
          and (e.player_id=s.player_id or e.related_player_id=s.player_id)
        order by e.minute desc,e.added_minute desc,e.event_second desc,e.created_at desc
        limit 1
      ) last_sub on true
      where s.fixture_id=p_fixture_id and s.team_id=p_team_id and s.player_id=p_related_player_id
    ),false) then
      raise exception 'The player going off is not currently on the pitch.';
    end if;
  elsif p_related_player_id is not null then
    raise exception 'A related player is only valid for a goal assist or substitution.';
  end if;

  select * into v_event
  from public.rtl_match_events
  where client_event_id = p_client_event_id;

  if found then
    if v_event.fixture_id is distinct from p_fixture_id
       or v_event.event_type is distinct from p_event_type
       or v_event.team_id is distinct from p_team_id
       or v_event.player_id is distinct from p_player_id
       or v_event.related_player_id is distinct from p_related_player_id
       or v_event.minute is distinct from p_minute
       or v_event.added_minute is distinct from p_added_minute
       or v_event.notes is distinct from p_notes
       or v_event.event_second is distinct from p_event_second then
      raise exception 'This event key was already used for a different event.';
    end if;
    return jsonb_build_object(
      'event_id', v_event.id,
      'duplicate', true,
      'home_score', v_fixture.home_score,
      'away_score', v_fixture.away_score
    );
  end if;

  insert into public.rtl_match_events(
    fixture_id, client_event_id, event_type, team_id, player_id,
    related_player_id, minute, added_minute, event_second, notes, recorded_by
  ) values (
    p_fixture_id, p_client_event_id, p_event_type, p_team_id, p_player_id,
    p_related_player_id, p_minute, p_added_minute, p_event_second, p_notes, auth.uid()
  )
  on conflict (client_event_id) where client_event_id is not null do nothing
  returning * into v_event;

  if not found then
    select * into v_event
    from public.rtl_match_events
    where client_event_id = p_client_event_id;
    if not found
       or v_event.fixture_id is distinct from p_fixture_id
       or v_event.event_type is distinct from p_event_type
       or v_event.team_id is distinct from p_team_id
       or v_event.player_id is distinct from p_player_id
       or v_event.related_player_id is distinct from p_related_player_id
       or v_event.minute is distinct from p_minute
       or v_event.added_minute is distinct from p_added_minute
       or v_event.notes is distinct from p_notes
       or v_event.event_second is distinct from p_event_second then
      raise exception 'This event key was already used for a different event.';
    end if;
    return jsonb_build_object(
      'event_id', v_event.id,
      'duplicate', true,
      'home_score', v_fixture.home_score,
      'away_score', v_fixture.away_score
    );
  end if;

  if p_event_type in ('goal', 'own_goal') or (p_event_type='penalty_scored' and coalesce(p_notes,'') not ilike '%penalty shootout%') then
    v_scoring_team := case
      when p_event_type = 'own_goal' and p_team_id = v_fixture.home_team_id
        then v_fixture.away_team_id
      when p_event_type = 'own_goal' and p_team_id = v_fixture.away_team_id
        then v_fixture.home_team_id
      else p_team_id
    end;

    update public.rtl_fixtures
    set home_score = coalesce(home_score, 0) + case when v_scoring_team = home_team_id then 1 else 0 end,
        away_score = coalesce(away_score, 0) + case when v_scoring_team = away_team_id then 1 else 0 end
    where id = p_fixture_id
    returning * into v_fixture;
  end if;

  return jsonb_build_object(
    'event_id', v_event.id,
    'duplicate', false,
    'home_score', v_fixture.home_score,
    'away_score', v_fixture.away_score
  );
end;
$function$;

revoke all on function public.rtl_record_match_event_atomic(uuid,uuid,text,uuid,uuid,uuid,integer,integer,text,integer) from public, anon;
grant execute on function public.rtl_record_match_event_atomic(uuid,uuid,text,uuid,uuid,uuid,integer,integer,text,integer) to authenticated;

-- Do not execute this draft on either RTL database before role-session tests.

-- Enable database change notifications for the public match centre.
do $publication$
begin
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='rtl_fixtures') then
    alter publication supabase_realtime add table public.rtl_fixtures;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='rtl_match_events') then
    alter publication supabase_realtime add table public.rtl_match_events;
  end if;
end;
$publication$;


-- Batch 63 review-only: allow public signed reads only for approved player
-- photos attached to an approved, public lineup in a published fixture.
-- The underlying rtl-player-photos bucket remains private.
drop policy if exists "Public read consented published lineup player photos" on storage.objects;
create policy "Public read consented published lineup player photos"
on storage.objects for select to anon, authenticated
using (
  bucket_id = 'rtl-player-photos'
  and name <> ''
  and exists (
    select 1
    from public.rtl_players p
    join public.rtl_matchday_selections ms on ms.player_id = p.id
    join public.rtl_fixture_team_sheets sh
      on sh.fixture_id = ms.fixture_id and sh.team_id = ms.team_id
    join public.rtl_fixtures f on f.id = ms.fixture_id
    join public.rtl_competitions c on c.id = f.competition_id
    where p.player_photo_path = storage.objects.name
      and p.player_photo_path is not null
      and p.public_profile_approved is true
      and (
        (p.date_of_birth is not null and p.date_of_birth <= (current_date - interval '18 years')::date)
        or p.guardian_consent_at is not null
      )
      and sh.review_status = 'approved'
      and sh.is_public is true
      and f.published_at is not null
      and c.is_published is true
  )
);


-- Batch 66 review-only: match player ratings.
create table if not exists public.rtl_match_player_ratings (
  id uuid primary key default gen_random_uuid(),
  fixture_id uuid not null references public.rtl_fixtures(id) on delete cascade,
  team_id uuid not null references public.rtl_teams(id) on delete cascade,
  player_id uuid not null references public.rtl_players(id) on delete cascade,
  rating numeric(3,1) not null check (rating >= 1.0 and rating <= 10.0),
  rated_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (fixture_id, player_id)
);
alter table public.rtl_match_player_ratings enable row level security;
revoke all on public.rtl_match_player_ratings from anon, authenticated;
grant select on public.rtl_match_player_ratings to anon, authenticated;
grant insert, update on public.rtl_match_player_ratings to authenticated;
drop policy if exists rtl_match_player_ratings_public_read on public.rtl_match_player_ratings;
create policy rtl_match_player_ratings_public_read
on public.rtl_match_player_ratings for select to anon, authenticated
using (exists (
  select 1 from public.rtl_fixtures f
  join public.rtl_competitions c on c.id=f.competition_id
  where f.id=rtl_match_player_ratings.fixture_id
    and f.published_at is not null and c.is_published is true
));
drop policy if exists rtl_match_player_ratings_staff_insert on public.rtl_match_player_ratings;
create policy rtl_match_player_ratings_staff_insert
on public.rtl_match_player_ratings for insert to authenticated
with check (
  rated_by=auth.uid()
  and (public.rtl_is_competition_manager() or public.rtl_is_assigned_youth_official(fixture_id) or public.rtl_can_manage_competition((select f.competition_id from public.rtl_fixtures f where f.id=fixture_id)))
);
drop policy if exists rtl_match_player_ratings_staff_update on public.rtl_match_player_ratings;
create policy rtl_match_player_ratings_staff_update
on public.rtl_match_player_ratings for update to authenticated
using (public.rtl_is_competition_manager() or public.rtl_is_assigned_youth_official(fixture_id) or public.rtl_can_manage_competition((select f.competition_id from public.rtl_fixtures f where f.id=fixture_id)))
with check (
  rated_by=auth.uid()
  and (public.rtl_is_competition_manager() or public.rtl_is_assigned_youth_official(fixture_id) or public.rtl_can_manage_competition((select f.competition_id from public.rtl_fixtures f where f.id=fixture_id)))
);

rollback;
