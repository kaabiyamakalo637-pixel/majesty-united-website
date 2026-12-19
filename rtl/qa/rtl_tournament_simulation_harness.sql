-- RTL Batch 29: isolated tournament simulation harness
-- SAFE DESIGN: temporary tables only. No public tables, persistent schema objects,
-- application RPCs, or real player/team data are touched.
-- Run only in a disposable QA SQL session. Do not use as a production migration.
-- All objects are TEMP and are dropped automatically when the session ends.

begin;

create temporary table rtl_qa_teams (
  scenario text not null,
  team_no integer not null,
  group_code text,
  primary key (scenario, team_no)
) on commit drop;

create temporary table rtl_qa_fixtures (
  scenario text not null,
  leg integer not null,
  round_no integer not null,
  group_code text,
  home_no integer not null,
  away_no integer not null,
  home_goals integer,
  away_goals integer,
  primary key (scenario, leg, round_no, home_no, away_no),
  check (home_no <> away_no),
  check (home_goals is null or home_goals >= 0),
  check (away_goals is null or away_goals >= 0)
) on commit drop;

create temporary table rtl_qa_standings (
  scenario text not null,
  group_code text not null,
  team_no integer not null,
  played integer not null,
  won integer not null,
  drawn integer not null,
  lost integer not null,
  goals_for integer not null,
  goals_against integer not null,
  goal_difference integer not null,
  points integer not null,
  primary key (scenario, group_code, team_no)
) on commit drop;

do $rtl_qa$
declare
  i integer;
  j integer;
  k integer;
  n integer;
  leg_no integer;
  round_no integer;
  group_sizes integer[];
  group_names text[] := array['A','B','C'];
  group_idx integer;
  team_offset integer;
  current_group text;
  pair_count integer;
  distinct_pairs integer;
  win_points integer := 3;
begin
  -- Scenario 1: 10-team single round-robin, each unordered pair exactly once.
  for i in 1..10 loop
    insert into rtl_qa_teams values ('league10_single', i, null);
  end loop;
  for i in 1..10 loop
    for j in (i + 1)..10 loop
      insert into rtl_qa_fixtures
      values ('league10_single', 1, ((i+j) % 9) + 1, null, i, j, null, null);
    end loop;
  end loop;
  select count(*), count(distinct least(home_no,away_no)::text || ':' || greatest(home_no,away_no)::text)
    into pair_count, distinct_pairs
  from rtl_qa_fixtures where scenario='league10_single';
  if pair_count <> 45 or distinct_pairs <> 45 then
    raise exception 'league10_single expected 45 unique pairings, got %, distinct %', pair_count, distinct_pairs;
  end if;

  -- Scenario 2: 10-team double round-robin, second leg reverses home/away.
  for i in 1..10 loop
    for j in (i + 1)..10 loop
      insert into rtl_qa_fixtures
      values ('league10_double', 1, ((i+j) % 9) + 1, null, i, j, null, null);
      insert into rtl_qa_fixtures
      values ('league10_double', 2, ((i+j+3) % 9) + 1, null, j, i, null, null);
    end loop;
  end loop;
  select count(*) into pair_count from rtl_qa_fixtures where scenario='league10_double';
  if pair_count <> 90 then
    raise exception 'league10_double expected 90 fixtures, got %', pair_count;
  end if;
  if exists (
    select 1 from rtl_qa_fixtures a
    where a.scenario='league10_double' and a.leg=1
      and not exists (
        select 1 from rtl_qa_fixtures b
        where b.scenario=a.scenario and b.leg=2
          and b.home_no=a.away_no and b.away_no=a.home_no
      )
  ) then
    raise exception 'double round-robin failed home/away reversal';
  end if;

  -- Scenario 3: 12 teams in three groups of four, six fixtures per group.
  for group_idx in 1..3 loop
    current_group := group_names[group_idx];
    team_offset := (group_idx-1)*4;
    for i in 1..4 loop
      insert into rtl_qa_teams values ('groups12', team_offset+i, current_group);
    end loop;
    for i in 1..4 loop
      for j in (i+1)..4 loop
        insert into rtl_qa_fixtures
        values ('groups12', 1, ((i+j) % 3)+1, current_group,
                team_offset+i, team_offset+j, null, null);
      end loop;
    end loop;
  end loop;
  select count(*) into pair_count from rtl_qa_fixtures where scenario='groups12';
  if pair_count <> 18 then
    raise exception 'groups12 expected 18 fixtures, got %', pair_count;
  end if;
  if exists (
    select 1 from rtl_qa_fixtures f
    join rtl_qa_teams h on h.scenario=f.scenario and h.team_no=f.home_no
    join rtl_qa_teams a on a.scenario=f.scenario and a.team_no=f.away_no
    where f.scenario='groups12' and h.group_code <> a.group_code
  ) then
    raise exception 'groups12 contains cross-group fixture';
  end if;

  -- Scenario 4: nine teams in uneven groups of 4, 3 and 2.
  group_sizes := array[4,3,2];
  team_offset := 0;
  for group_idx in 1..3 loop
    current_group := group_names[group_idx];
    n := group_sizes[group_idx];
    for i in 1..n loop
      insert into rtl_qa_teams values ('groups9_uneven', team_offset+i, current_group);
    end loop;
    for i in 1..n loop
      for j in (i+1)..n loop
        insert into rtl_qa_fixtures
        values ('groups9_uneven', 1, ((i+j) % greatest(n-1,1))+1,
                current_group, team_offset+i, team_offset+j, null, null);
      end loop;
    end loop;
    team_offset := team_offset+n;
  end loop;
  select count(*) into pair_count from rtl_qa_fixtures where scenario='groups9_uneven';
  if pair_count <> 10 then
    raise exception 'groups9_uneven expected 10 fixtures for 4/3/2 groups, got %', pair_count;
  end if;

  -- Scenario 5: all 16 group labels A-P are representable and unique.
  for i in 1..16 loop
    insert into rtl_qa_teams values ('groups16_labels', i, chr(64+i));
  end loop;
  if (select count(distinct group_code) from rtl_qa_teams where scenario='groups16_labels') <> 16 then
    raise exception 'groups16_labels expected 16 distinct group labels';
  end if;
  if (select min(group_code) from rtl_qa_teams where scenario='groups16_labels') <> 'A'
     or (select max(group_code) from rtl_qa_teams where scenario='groups16_labels') <> 'P' then
    raise exception 'groups16_labels expected A through P';
  end if;

  -- Scenario 6: points-for-win parameter must affect standings consistently.
  insert into rtl_qa_teams values ('points_config',1,'A'),('points_config',2,'A'),('points_config',3,'A');
  insert into rtl_qa_fixtures values
    ('points_config',1,1,'A',1,2,2,0),
    ('points_config',1,2,'A',2,3,1,1),
    ('points_config',1,3,'A',1,3,0,1);
  insert into rtl_qa_standings
  select 'points_config','A',t.team_no,
    count(f.*)::integer,
    count(f.*) filter (where (f.home_no=t.team_no and f.home_goals>f.away_goals)
                            or (f.away_no=t.team_no and f.away_goals>f.home_goals))::integer,
    count(f.*) filter (where f.home_goals=f.away_goals)::integer,
    count(f.*) filter (where (f.home_no=t.team_no and f.home_goals<f.away_goals)
                            or (f.away_no=t.team_no and f.away_goals<f.home_goals))::integer,
    coalesce(sum(case when f.home_no=t.team_no then f.home_goals else f.away_goals end),0)::integer,
    coalesce(sum(case when f.home_no=t.team_no then f.away_goals else f.home_goals end),0)::integer,
    (coalesce(sum(case when f.home_no=t.team_no then f.home_goals else f.away_goals end),0)
     - coalesce(sum(case when f.home_no=t.team_no then f.away_goals else f.home_goals end),0))::integer,
    (count(f.*) filter (where (f.home_no=t.team_no and f.home_goals>f.away_goals)
                              or (f.away_no=t.team_no and f.away_goals>f.home_goals))*win_points
     + count(f.*) filter (where f.home_goals=f.away_goals))::integer
  from rtl_qa_teams t
  left join rtl_qa_fixtures f on f.scenario=t.scenario
    and (f.home_no=t.team_no or f.away_no=t.team_no)
    and f.home_goals is not null and f.away_goals is not null
  where t.scenario='points_config'
  group by t.team_no;
  if (select points from rtl_qa_standings where scenario='points_config' and team_no=1) <> 3 then
    raise exception 'points_config expected team 1 to have 3 points under 3-point win rule';
  end if;
  if (select count(*) from rtl_qa_standings where scenario='points_config') <> 3 then
    raise exception 'points_config expected three standings rows';
  end if;

  -- Scenario 7: idempotency assertion model. Unique key must reject duplicate pairing
  -- for the same scenario, leg and round. A second insertion is expected to conflict.
  begin
    insert into rtl_qa_fixtures
    values ('league10_single',1,1,null,1,2,null,null);
    raise exception 'idempotency test failed: duplicate fixture insert was accepted';
  exception when unique_violation then
    null;
  end;

  -- Global fixture integrity assertions.
  if exists (select 1 from rtl_qa_fixtures where home_no=away_no) then
    raise exception 'self-fixture detected';
  end if;
  if exists (select 1 from rtl_qa_fixtures where home_goals<0 or away_goals<0) then
    raise exception 'negative score detected';
  end if;
end
$rtl_qa$;

-- Result summary. A successful run returns these expected counts.
select scenario, count(*) as fixture_count
from rtl_qa_fixtures
group by scenario
order by scenario;

-- Deliberately roll back. Temporary objects are session-scoped and no persistent
-- RTL table is modified. Remove this ROLLBACK only if adapting the harness in an
-- explicitly disposable QA session and after reviewing every statement.
rollback;
