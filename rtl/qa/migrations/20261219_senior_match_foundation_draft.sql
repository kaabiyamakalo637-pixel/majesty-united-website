-- RTL Batch 32: senior match schema extension draft.
-- REVIEW ONLY. DO NOT EXECUTE on either existing Supabase project.
-- Target: isolated QA database cloned from modern staging after backup.
-- Existing senior tables and rows are preserved. No legacy table is renamed or dropped.

begin;

-- 1. Scoped authorisation helpers. These are used only by the new senior tables.
create or replace function public.rtl_senior_can_manage_fixture(p_fixture_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.rtl_senior_fixtures f
    join public.rtl_competitions c on c.id = f.competition_id
    where f.id = p_fixture_id
      and (
        public.rtl_is_competition_manager()
        or public.rtl_is_league_organiser_for_organization(c.owner_organization_id)
      )
  );
$$;

create or replace function public.rtl_senior_can_manage_club(p_club_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.rtl_senior_clubs sc
    where sc.id = p_club_id
      and (
        public.rtl_is_competition_manager()
        or public.rtl_is_league_organiser_for_organization(
          (select c.owner_organization_id
           from public.rtl_competitions c
           where c.id = sc.competition_id)
        )
        or public.rtl_is_club_manager_for(sc.organization_id)
      )
  );
$$;

create or replace function public.rtl_senior_can_control_fixture(p_fixture_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select public.rtl_senior_can_manage_fixture(p_fixture_id)
      or public.rtl_is_assigned_senior_official(p_fixture_id);
$$;

-- SECURITY DEFINER helper functions are callable only by authenticated callers.
-- RLS policies use these helpers. Anonymous and PUBLIC execution are denied.
revoke all on function public.rtl_senior_can_manage_fixture(uuid) from public, anon;
revoke all on function public.rtl_senior_can_manage_club(uuid) from public, anon;
revoke all on function public.rtl_senior_can_control_fixture(uuid) from public, anon;
grant execute on function public.rtl_senior_can_manage_fixture(uuid) to authenticated;
grant execute on function public.rtl_senior_can_manage_club(uuid) to authenticated;
grant execute on function public.rtl_senior_can_control_fixture(uuid) to authenticated;

-- 2. Match state. Fixture lifecycle status remains unchanged.
create table public.rtl_senior_match_states (
  fixture_id uuid primary key references public.rtl_senior_fixtures(id) on delete cascade,
  period_code text not null default 'scheduled'
    check (period_code in (
      'scheduled','first_half','paused','half_time','second_half',
      'normal_time_end','extra_time_first_half','extra_time_half_time',
      'extra_time_second_half','extra_time_end','penalties','completed'
    )),
  elapsed_seconds integer not null default 0 check (elapsed_seconds >= 0),
  clock_started_at timestamptz,
  first_half_minutes integer not null default 45 check (first_half_minutes between 1 and 90),
  second_half_minutes integer not null default 45 check (second_half_minutes between 1 and 90),
  extra_time_period_minutes integer not null default 15 check (extra_time_period_minutes between 1 and 30),
  max_substitutions_per_team integer not null default 5 check (max_substitutions_per_team between 0 and 11),
  max_substitution_windows integer not null default 3 check (max_substitution_windows between 0 and 6),
  max_extra_time_substitutions integer not null default 1 check (max_extra_time_substitutions between 0 and 5),
  state_version bigint not null default 1 check (state_version > 0),
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now(),
  check (
    (period_code in ('first_half','second_half','extra_time_first_half','extra_time_second_half')
      and clock_started_at is not null)
    or
    (period_code not in ('first_half','second_half','extra_time_first_half','extra_time_second_half')
      and clock_started_at is null)
  )
);

-- 3. Team-sheet parent and player selection records.
create table public.rtl_senior_team_sheets (
  id uuid primary key default gen_random_uuid(),
  fixture_id uuid not null references public.rtl_senior_fixtures(id) on delete cascade,
  club_id uuid not null references public.rtl_senior_clubs(id) on delete restrict,
  submitted_by uuid references auth.users(id) on delete set null,
  submitted_at timestamptz,
  review_status text not null default 'draft'
    check (review_status in ('draft','submitted','approved','rejected','rectification_requested')),
  is_public boolean not null default false,
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  review_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (fixture_id, club_id),
  check (review_status <> 'approved' or submitted_at is not null),
  check (not is_public or review_status = 'approved')
);

create table public.rtl_senior_team_sheet_players (
  id uuid primary key default gen_random_uuid(),
  team_sheet_id uuid not null references public.rtl_senior_team_sheets(id) on delete cascade,
  player_id uuid not null references public.rtl_senior_players(id) on delete restrict,
  is_starting boolean not null default false,
  shirt_number integer not null check (shirt_number between 1 and 99),
  is_captain boolean not null default false,
  is_goalkeeper boolean not null default false,
  display_order integer not null default 0 check (display_order >= 0),
  created_at timestamptz not null default now(),
  unique (team_sheet_id, player_id),
  unique (team_sheet_id, shirt_number),
  check (not is_captain or is_starting),
  check (not is_goalkeeper or is_starting)
);

create index rtl_senior_team_sheet_players_order_idx
  on public.rtl_senior_team_sheet_players(team_sheet_id, display_order);

-- 4. Substitution history.
create table public.rtl_senior_match_substitutions (
  id uuid primary key default gen_random_uuid(),
  fixture_id uuid not null references public.rtl_senior_fixtures(id) on delete cascade,
  club_id uuid not null references public.rtl_senior_clubs(id) on delete restrict,
  player_off_id uuid not null references public.rtl_senior_players(id) on delete restrict,
  player_on_id uuid not null references public.rtl_senior_players(id) on delete restrict,
  period_code text not null check (period_code in (
    'first_half','second_half','extra_time_first_half','extra_time_second_half'
  )),
  elapsed_seconds integer not null check (elapsed_seconds >= 0),
  minute integer not null check (minute between 0 and 150),
  added_time_minute integer not null default 0 check (added_time_minute between 0 and 30),
  client_event_id uuid not null,
  recorded_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  check (player_off_id <> player_on_id),
  unique (fixture_id, client_event_id)
);
create index rtl_senior_substitutions_fixture_idx
  on public.rtl_senior_match_substitutions(fixture_id, elapsed_seconds);

-- 5. Shootout records. Regulation score columns are not changed by these rows.
create table public.rtl_senior_match_shootout_kicks (
  id uuid primary key default gen_random_uuid(),
  fixture_id uuid not null references public.rtl_senior_fixtures(id) on delete cascade,
  sequence_number integer not null check (sequence_number > 0),
  round_number integer not null check (round_number > 0),
  club_id uuid not null references public.rtl_senior_clubs(id) on delete restrict,
  player_id uuid not null references public.rtl_senior_players(id) on delete restrict,
  result text not null check (result in ('scored','missed','saved','woodwork')),
  client_event_id uuid not null,
  recorded_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (fixture_id, sequence_number),
  unique (fixture_id, round_number, player_id),
  unique (fixture_id, client_event_id)
);
create index rtl_senior_shootout_fixture_idx
  on public.rtl_senior_match_shootout_kicks(fixture_id, sequence_number);

-- 6. Event idempotency. Existing rows remain valid and null.
alter table public.rtl_senior_match_events
  add column client_event_id uuid;
create unique index rtl_senior_events_client_event_uidx
  on public.rtl_senior_match_events(fixture_id, client_event_id)
  where client_event_id is not null;

-- 7. RLS for all new tables.
alter table public.rtl_senior_match_states enable row level security;
alter table public.rtl_senior_team_sheets enable row level security;
alter table public.rtl_senior_team_sheet_players enable row level security;
alter table public.rtl_senior_match_substitutions enable row level security;
alter table public.rtl_senior_match_shootout_kicks enable row level security;

create policy senior_match_states_staff_read on public.rtl_senior_match_states
for select to authenticated
using (public.rtl_senior_can_control_fixture(fixture_id));

create policy senior_match_states_public_read on public.rtl_senior_match_states
for select to anon, authenticated
using (
  exists (
    select 1 from public.rtl_senior_fixtures f
    join public.rtl_competitions c on c.id=f.competition_id
    where f.id=fixture_id and c.is_published
      and f.status in ('scheduled','live','half_time','completed','postponed')
  )
);

create policy senior_team_sheets_scope_read on public.rtl_senior_team_sheets
for select to authenticated
using (
  public.rtl_senior_can_control_fixture(fixture_id)
  or public.rtl_senior_can_manage_club(club_id)
);

create policy senior_team_sheets_public_read on public.rtl_senior_team_sheets
for select to anon, authenticated
using (
  review_status='approved' and is_public
  and exists (
    select 1 from public.rtl_senior_fixtures f
    join public.rtl_competitions c on c.id=f.competition_id
    where f.id=fixture_id and c.is_published
      and f.status in ('scheduled','live','half_time','completed')
  )
);

create policy senior_team_sheets_club_submit on public.rtl_senior_team_sheets
for insert to authenticated
with check (
  public.rtl_senior_can_manage_club(club_id)
  and review_status in ('draft','submitted')
  and reviewed_by is null and reviewed_at is null and is_public=false
);

create policy senior_team_sheets_club_update on public.rtl_senior_team_sheets
for update to authenticated
using (public.rtl_senior_can_manage_club(club_id))
with check (
  public.rtl_senior_can_manage_club(club_id)
  and review_status in ('draft','submitted')
  and reviewed_by is null and reviewed_at is null and is_public=false
);

create policy senior_team_sheets_staff_review on public.rtl_senior_team_sheets
for update to authenticated
using (public.rtl_senior_can_manage_fixture(fixture_id))
with check (public.rtl_senior_can_manage_fixture(fixture_id));

create policy senior_team_sheet_players_scope_read on public.rtl_senior_team_sheet_players
for select to authenticated
using (
  exists (
    select 1 from public.rtl_senior_team_sheets s
    where s.id=team_sheet_id
      and (public.rtl_senior_can_control_fixture(s.fixture_id)
        or public.rtl_senior_can_manage_club(s.club_id))
  )
);

create policy senior_team_sheet_players_public_read on public.rtl_senior_team_sheet_players
for select to anon, authenticated
using (
  exists (
    select 1 from public.rtl_senior_team_sheets s
    join public.rtl_senior_fixtures f on f.id=s.fixture_id
    join public.rtl_competitions c on c.id=f.competition_id
    join public.rtl_senior_players p on p.id = public.rtl_senior_team_sheet_players.player_id
    where s.id=team_sheet_id and s.review_status='approved'
      and s.is_public and c.is_published
      and f.status in ('scheduled','live','half_time','completed')
      and p.public_profile_approved is true
      and p.guardian_consent_at is not null
  )
);

create policy senior_team_sheet_players_club_write on public.rtl_senior_team_sheet_players
for all to authenticated
using (
  exists (select 1 from public.rtl_senior_team_sheets s
    where s.id=team_sheet_id and public.rtl_senior_can_manage_club(s.club_id)
      and s.review_status in ('draft','submitted'))
)
with check (
  exists (select 1 from public.rtl_senior_team_sheets s
    where s.id=team_sheet_id and public.rtl_senior_can_manage_club(s.club_id)
      and s.review_status in ('draft','submitted'))
);

create policy senior_substitutions_official_read on public.rtl_senior_match_substitutions
for select to authenticated
using (public.rtl_senior_can_control_fixture(fixture_id));

create policy senior_substitutions_public_read on public.rtl_senior_match_substitutions
for select to anon, authenticated
using (
  exists (select 1 from public.rtl_senior_fixtures f
    join public.rtl_competitions c on c.id=f.competition_id
    where f.id=fixture_id and c.is_published
      and f.status in ('live','half_time','completed'))
);

create policy senior_shootout_official_read on public.rtl_senior_match_shootout_kicks
for select to authenticated
using (public.rtl_senior_can_control_fixture(fixture_id));

create policy senior_shootout_public_read on public.rtl_senior_match_shootout_kicks
for select to anon, authenticated
using (
  exists (select 1 from public.rtl_senior_fixtures f
    join public.rtl_competitions c on c.id=f.competition_id
    where f.id=fixture_id and c.is_published
      and f.status in ('live','half_time','completed'))
);

-- No direct INSERT/UPDATE/DELETE policies are created for match state,
-- substitutions or shootout kicks. Writes must go through reviewed RPCs.
-- Team-sheet approval also requires a transactional validation RPC.
-- Those RPCs are intentionally a separate reviewed implementation gate.

grant select on public.rtl_senior_match_states,
  public.rtl_senior_team_sheets,
  public.rtl_senior_team_sheet_players,
  public.rtl_senior_match_substitutions,
  public.rtl_senior_match_shootout_kicks to anon, authenticated;
grant insert, update on public.rtl_senior_team_sheets to authenticated;
grant insert, update, delete on public.rtl_senior_team_sheet_players to authenticated;
grant execute on function public.rtl_senior_can_manage_fixture(uuid) to authenticated;
grant execute on function public.rtl_senior_can_manage_club(uuid) to authenticated;
grant execute on function public.rtl_senior_can_control_fixture(uuid) to authenticated;

commit;

-- IMPORTANT REVIEW GAPS:
-- A. This draft does not yet implement transactional RPCs for state transitions,
--    team-sheet submission/approval, substitutions, event+score writes or shootout.
-- B. Public substitution/shootout visibility needs explicit privacy review.
-- C. Existing senior club/player public consent rules must be joined into public
--    team-sheet player reads before deployment.
-- D. Validate role helper execution grants and SECURITY DEFINER search_path.
-- E. Add tests for cross-club player injection, concurrent approvals, and kick order.
