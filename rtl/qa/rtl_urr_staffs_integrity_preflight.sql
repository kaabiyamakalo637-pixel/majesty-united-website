-- RTL Batch 85: read-only preflight for URR STAFFS senior integrity migration.
-- Run against an isolated copy first. Every query is read-only.

-- 1. Fixture teams whose competition differs from the fixture competition.
select f.id fixture_id, f.competition_id,
       h.competition_id home_competition_id,
       a.competition_id away_competition_id
from public.rtl_senior_fixtures f
left join public.rtl_senior_clubs h on h.id=f.home_club_id
left join public.rtl_senior_clubs a on a.id=f.away_club_id
where h.id is null or a.id is null
   or h.competition_id <> f.competition_id
   or a.competition_id <> f.competition_id;

-- 2. Events with a non-participating club.
select e.id event_id,e.fixture_id,e.club_id,f.home_club_id,f.away_club_id
from public.rtl_senior_match_events e
join public.rtl_senior_fixtures f on f.id=e.fixture_id
where e.club_id is not null
  and e.club_id not in (f.home_club_id,f.away_club_id);

-- 3. Events whose primary player does not belong to event club.
select e.id event_id,e.fixture_id,e.club_id,e.player_id,p.club_id player_club_id
from public.rtl_senior_match_events e
left join public.rtl_senior_players p on p.id=e.player_id
where e.player_id is not null
  and (p.id is null or p.club_id is distinct from e.club_id);

-- 4. Related event players outside either participating club.
select e.id event_id,e.fixture_id,e.related_player_id,p.club_id related_player_club_id
from public.rtl_senior_match_events e
join public.rtl_senior_fixtures f on f.id=e.fixture_id
left join public.rtl_senior_players p on p.id=e.related_player_id
where e.related_player_id is not null
  and (p.id is null or p.club_id not in (f.home_club_id,f.away_club_id));

-- 5. Appearances whose club is not a fixture participant or player belongs to another club.
select a.id appearance_id,a.fixture_id,a.club_id,a.player_id,
       f.home_club_id,f.away_club_id,p.club_id player_club_id
from public.rtl_senior_player_match_appearances a
left join public.rtl_senior_fixtures f on f.id=a.fixture_id
left join public.rtl_senior_players p on p.id=a.player_id
where f.id is null or p.id is null
   or a.club_id not in (f.home_club_id,f.away_club_id)
   or p.club_id is distinct from a.club_id;

-- 6. Competitions not classified as senior leagues, but currently have senior club records.
select distinct c.id,c.name,c.competition_kind,cc.competition_type
from public.rtl_senior_clubs sc
join public.rtl_competitions c on c.id=sc.competition_id
left join public.rtl_competition_categories cc on cc.id=c.category_id
where c.competition_kind <> 'league' or cc.competition_type is distinct from 'senior';

-- Expected result for each query: zero rows before applying the trigger migration.
-- Non-zero rows require a reviewed data repair plan. Do not delete or rewrite legacy records automatically.
