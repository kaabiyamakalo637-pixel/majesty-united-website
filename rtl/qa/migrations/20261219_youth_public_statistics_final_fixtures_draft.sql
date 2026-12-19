-- RTL Batch 43: youth public statistics completion-state correction.
-- DRAFT ONLY. Do not execute on existing staging or production databases.
-- Requires review and role-based validation in a disposable QA database.

begin;

create or replace view public.rtl_youth_player_statistics
with (security_barrier=true)
as
with appearance_totals as (
  select a.player_id,
         a.team_id,
         count(distinct a.fixture_id)::integer as appearances,
         coalesce(sum(a.minutes_played),0::bigint)::integer as minutes_played
  from public.rtl_player_match_appearances a
  join public.rtl_fixtures f
    on f.id=a.fixture_id
   and f.status='full_time'::public.rtl_fixture_status
   and f.published_at is not null
  group by a.player_id,a.team_id
),
event_totals as (
  select p1.id as player_id,
         t1.id as team_id,
         count(e.id) filter (
           where f.id is not null
             and e.event_type=any(array['goal'::text,'penalty_goal'::text])
             and e.player_id=p1.id
         )::integer as goals,
         count(e.id) filter (
           where f.id is not null
             and e.event_type=any(array['goal'::text,'penalty_goal'::text])
             and e.related_player_id=p1.id
         )::integer as assists
  from public.rtl_players p1
  join public.rtl_team_squads ts1 on ts1.player_id=p1.id
  join public.rtl_teams t1 on t1.id=ts1.team_id
  left join public.rtl_match_events e
    on (e.player_id=p1.id or e.related_player_id=p1.id)
   and e.team_id=t1.id
  left join public.rtl_fixtures f
    on f.id=e.fixture_id
   and f.competition_id=t1.competition_id
   and f.status='full_time'::public.rtl_fixture_status
   and f.published_at is not null
  group by p1.id,t1.id
)
select p.id as player_id,
       p.full_name,
       t.id as team_id,
       t.display_name as team_name,
       c.name as competition_name,
       coalesce(a.appearances,0) as appearances,
       coalesce(a.minutes_played,0) as minutes_played,
       coalesce(et.goals,0) as goals,
       coalesce(et.assists,0) as assists
from public.rtl_players p
join public.rtl_team_squads ts on ts.player_id=p.id
join public.rtl_teams t on t.id=ts.team_id
join public.rtl_competitions c on c.id=t.competition_id
join public.rtl_organizations o on o.id=p.organization_id
join public.rtl_competition_entries ce
  on ce.competition_id=t.competition_id
 and ce.organization_id=t.organization_id
 and ce.entry_status='approved'::public.rtl_review_status
left join appearance_totals a on a.player_id=p.id and a.team_id=t.id
left join event_totals et on et.player_id=p.id and et.team_id=t.id
where p.registration_status='approved'::public.rtl_review_status
  and o.status='approved'::public.rtl_review_status
  and c.is_published
  and p.public_profile_approved=true
  and p.guardian_consent_at is not null;

-- Preserve existing anon/authenticated SELECT grants and view options.
-- Confirm these after applying in disposable QA.
select has_table_privilege('anon','public.rtl_youth_player_statistics','select')
       as anon_select,
       has_table_privilege('authenticated','public.rtl_youth_player_statistics','select')
       as authenticated_select;

-- Ensure no published non-full-time fixture contributes through the view.
-- Compare fixture source states with public view totals using QA seed data.
select f.status,
       f.published_at is not null as published,
       count(*) as fixtures
from public.rtl_fixtures f
group by f.status,(f.published_at is not null)
order by f.status;

rollback;
