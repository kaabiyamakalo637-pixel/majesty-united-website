-- REVIEW-ONLY DRAFT. DO NOT APPLY TO LIVE STAGING OR PRODUCTION.
-- RTL Batch 80: dedicated URR STAFFS scope for the URR Third Division.
-- Uses a separate group/assignment model. Does not alter rtl_staff_role enum.
-- Authorization helper is kept outside the exposed public API schema.
-- Main Admin / RTL Staff retain existing global permissions.

begin;

create table if not exists public.rtl_senior_management_groups (
  id uuid primary key default gen_random_uuid(),
  competition_id uuid not null unique
    references public.rtl_competitions(id) on delete restrict,
  group_name text not null default 'URR STAFFS'
    check (group_name = 'URR STAFFS'),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);

create table if not exists public.rtl_senior_management_assignments (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null
    references public.rtl_senior_management_groups(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null,
  unique (group_id, user_id)
);

create index if not exists rtl_senior_management_assignments_user_active_idx
  on public.rtl_senior_management_assignments(user_id, is_active);

alter table public.rtl_senior_management_groups enable row level security;
alter table public.rtl_senior_management_assignments enable row level security;

revoke all on public.rtl_senior_management_groups from anon, authenticated;
revoke all on public.rtl_senior_management_assignments from anon, authenticated;
grant select, insert, update, delete on public.rtl_senior_management_groups to authenticated;
grant select, insert, update, delete on public.rtl_senior_management_assignments to authenticated;

drop policy if exists rtl_senior_management_groups_global_admin on public.rtl_senior_management_groups;
create policy rtl_senior_management_groups_global_admin
  on public.rtl_senior_management_groups
  for all to authenticated
  using (public.rtl_is_competition_manager())
  with check (public.rtl_is_competition_manager());

drop policy if exists rtl_senior_management_assignments_global_admin on public.rtl_senior_management_assignments;
create policy rtl_senior_management_assignments_global_admin
  on public.rtl_senior_management_assignments
  for all to authenticated
  using (public.rtl_is_competition_manager())
  with check (public.rtl_is_competition_manager());

-- Assigned URR STAFFS users may read only their own assignment.
drop policy if exists rtl_senior_management_assignments_self_read on public.rtl_senior_management_assignments;
create policy rtl_senior_management_assignments_self_read
  on public.rtl_senior_management_assignments
  for select to authenticated
  using (user_id = (select auth.uid()) and is_active);

-- Assigned users may read the group metadata for their own active assignment.
drop policy if exists rtl_senior_management_groups_assigned_read on public.rtl_senior_management_groups;
create policy rtl_senior_management_groups_assigned_read
  on public.rtl_senior_management_groups
  for select to authenticated
  using (
    is_active and exists (
      select 1
      from public.rtl_senior_management_assignments a
      where a.group_id = rtl_senior_management_groups.id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  );

-- Keep SECURITY DEFINER helpers outside the exposed public schema.
create schema if not exists rtl_private authorization postgres;
revoke all on schema rtl_private from public, anon;
grant usage on schema rtl_private to authenticated;

-- Restrict this management group to senior competitions only.
create or replace function rtl_private.enforce_senior_competition_group()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if not exists (
    select 1
    from public.rtl_competitions c
    join public.rtl_competition_categories cc on cc.id = c.category_id
    where c.id = new.competition_id
      and c.competition_kind = 'league'
      and cc.competition_type = 'senior'
  ) then
    raise exception 'URR STAFFS groups require a senior league competition';
  end if;
  return new;
end;
$function$;

revoke all on function rtl_private.enforce_senior_competition_group() from public, anon, authenticated;

drop trigger if exists rtl_senior_management_group_competition_guard on public.rtl_senior_management_groups;
create trigger rtl_senior_management_group_competition_guard
before insert or update of competition_id on public.rtl_senior_management_groups
for each row execute function rtl_private.enforce_senior_competition_group();


create or replace function rtl_private.is_urr_staff_for_competition(target_competition uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select exists (
    select 1
    from public.rtl_senior_management_groups g
    join public.rtl_senior_management_assignments a on a.group_id = g.id
    where g.competition_id = target_competition
      and g.group_name = 'URR STAFFS'
      and g.is_active
      and a.user_id = (select auth.uid())
      and a.is_active
  );
$function$;

revoke all on function rtl_private.is_urr_staff_for_competition(uuid) from public, anon;
grant execute on function rtl_private.is_urr_staff_for_competition(uuid) to authenticated;

-- URR STAFFS may manage senior clubs belonging to the assigned competition.
drop policy if exists rtl_senior_clubs_urr_staff_manage on public.rtl_senior_clubs;
create policy rtl_senior_clubs_urr_staff_manage
  on public.rtl_senior_clubs for all to authenticated
  using (rtl_private.is_urr_staff_for_competition(competition_id))
  with check (rtl_private.is_urr_staff_for_competition(competition_id));

-- Player scope is inherited from the player's senior club competition.
drop policy if exists rtl_senior_players_urr_staff_manage on public.rtl_senior_players;
create policy rtl_senior_players_urr_staff_manage
  on public.rtl_senior_players for all to authenticated
  using (exists (
    select 1 from public.rtl_senior_clubs c
    where c.id = rtl_senior_players.club_id
      and rtl_private.is_urr_staff_for_competition(c.competition_id)
  ))
  with check (exists (
    select 1 from public.rtl_senior_clubs c
    where c.id = rtl_senior_players.club_id
      and rtl_private.is_urr_staff_for_competition(c.competition_id)
  ));

-- Fixture scope is directly bound to competition_id.
drop policy if exists rtl_senior_fixtures_urr_staff_manage on public.rtl_senior_fixtures;
create policy rtl_senior_fixtures_urr_staff_manage
  on public.rtl_senior_fixtures for all to authenticated
  using (rtl_private.is_urr_staff_for_competition(competition_id))
  with check (rtl_private.is_urr_staff_for_competition(competition_id));

-- Match events inherit scope through their fixture.
drop policy if exists rtl_senior_events_urr_staff_manage on public.rtl_senior_match_events;
create policy rtl_senior_events_urr_staff_manage
  on public.rtl_senior_match_events for all to authenticated
  using (exists (
    select 1 from public.rtl_senior_fixtures f
    where f.id = rtl_senior_match_events.fixture_id
      and rtl_private.is_urr_staff_for_competition(f.competition_id)
  ))
  with check (exists (
    select 1 from public.rtl_senior_fixtures f
    where f.id = rtl_senior_match_events.fixture_id
      and rtl_private.is_urr_staff_for_competition(f.competition_id)
  ));

-- Player appearances inherit scope through their fixture.
drop policy if exists rtl_senior_appearances_urr_staff_manage on public.rtl_senior_player_match_appearances;
create policy rtl_senior_appearances_urr_staff_manage
  on public.rtl_senior_player_match_appearances for all to authenticated
  using (exists (
    select 1 from public.rtl_senior_fixtures f
    where f.id = rtl_senior_player_match_appearances.fixture_id
      and rtl_private.is_urr_staff_for_competition(f.competition_id)
  ))
  with check (exists (
    select 1 from public.rtl_senior_fixtures f
    where f.id = rtl_senior_player_match_appearances.fixture_id
      and rtl_private.is_urr_staff_for_competition(f.competition_id)
  ));

commit;

-- Deliberately no INSERT seed:
-- The competition id must be confirmed against the intended URR Third Division record.
-- Main Admin must create the group row and assign named staff users after review.
-- No organisation is auto-created and no current user is granted access.
