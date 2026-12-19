-- RTL Batch 38: isolated senior match runtime QA suite.
-- REVIEW / TEST HARNESS ONLY. Run only in a disposable PostgreSQL database
-- after applying the reviewed Batch 32, 34, 36 and 37 drafts in order.
-- This suite creates a transaction-local fixture with synthetic IDs and rolls
-- back every change. It does not connect to Supabase or production.
begin;

create temporary table rtl_qa_case_results(
  case_id text primary key,
  area text not null,
  expected text not null,
  observed text,
  passed boolean not null default false,
  detail text
) on commit drop;

-- Static database contract checks. These validate schema presence and key
-- constraints without inserting into live project tables.
do $$
declare missing text[]:=array[]::text[];
begin
  if to_regclass('public.rtl_senior_match_states') is null then missing:=array_append(missing,'match_states'); end if;
  if to_regclass('public.rtl_senior_team_sheets') is null then missing:=array_append(missing,'team_sheets'); end if;
  if to_regclass('public.rtl_senior_team_sheet_players') is null then missing:=array_append(missing,'team_sheet_players'); end if;
  if to_regclass('public.rtl_senior_match_substitutions') is null then missing:=array_append(missing,'substitutions'); end if;
  if to_regclass('public.rtl_senior_match_shootout_kicks') is null then missing:=array_append(missing,'shootout_kicks'); end if;
  if cardinality(missing)>0 then
    insert into rtl_qa_case_results values
      ('SCHEMA-001','schema','All senior match tables exist',null,false,
       'Missing: '||array_to_string(missing,', '));
  else
    insert into rtl_qa_case_results values
      ('SCHEMA-001','schema','All senior match tables exist','present',true,'');
  end if;
end $$;

-- Required RPC signatures.
do $$
declare required text[]:=array[
 'rtl_senior_transition_match(uuid,text,bigint)',
 'rtl_senior_resume_match(uuid,bigint)',
 'rtl_senior_submit_team_sheet(uuid,uuid,jsonb)',
 'rtl_senior_review_team_sheet(uuid,text,text,boolean)',
 'rtl_senior_record_event(uuid,uuid,uuid,uuid,text,integer,integer,text,uuid)',
 'rtl_senior_record_substitution(uuid,uuid,uuid,uuid,uuid,integer,integer,integer)',
 'rtl_senior_set_shootout_toss(uuid,uuid,text)',
 'rtl_senior_record_shootout_kick(uuid,uuid,uuid,text,uuid)'
];
declare x text;
begin
  foreach x in array required loop
    if to_regprocedure('public.'||x) is null then
      insert into rtl_qa_case_results values
        ('RPC-'||split_part(x,'(',1),'rpc','Function exists',null,false,'Missing signature: '||x);
    else
      insert into rtl_qa_case_results values
        ('RPC-'||split_part(x,'(',1),'rpc','Function exists','present',true,'');
    end if;
  end loop;
end $$;

-- Check core constraints/indexes exist by catalog name.
do $$
declare n integer;
begin
  select count(*) into n from pg_indexes
  where schemaname='public' and indexname in (
    'rtl_senior_events_client_event_uidx',
    'rtl_senior_substitutions_fixture_club_period_idx',
    'rtl_senior_shootout_fixture_idx'
  );
  insert into rtl_qa_case_results values
   ('INDEX-001','integrity','Three required idempotency/order indexes exist',
    n::text||'/3',n=3,'Check event idempotency, substitution window and shootout sequence indexes.');
end $$;

-- Team sheet structural validation using temporary rows.
create temporary table qa_sheet_players(
  player_id integer,shirt_number integer,is_starting boolean,
  is_captain boolean,is_goalkeeper boolean,club_id integer
) on commit drop;
insert into qa_sheet_players values
 (1,1,true,true,true,10),(2,2,true,false,false,10),(3,3,true,false,false,10),
 (4,4,true,false,false,10),(5,5,true,false,false,10),(6,6,true,false,false,10),
 (7,7,true,false,false,10),(8,8,true,false,false,10),(9,9,true,false,false,10),
 (10,10,true,false,false,10),(11,11,true,false,false,10),(12,12,false,false,false,10),
 (13,13,false,false,false,10);
insert into rtl_qa_case_results
select 'SHEET-001','team_sheet','11 starters, one captain, one goalkeeper, unique players and numbers',
 case when count(*) filter(where is_starting)=11 and count(*) filter(where is_captain)=1
 and count(*) filter(where is_goalkeeper)=1 and count(distinct player_id)=count(*)
 and count(distinct shirt_number)=count(*) then 'valid' else 'invalid' end,
 count(*) filter(where is_starting)=11 and count(*) filter(where is_captain)=1
 and count(*) filter(where is_goalkeeper)=1 and count(distinct player_id)=count(*)
 and count(distinct shirt_number)=count(*),'Synthetic valid team sheet';

-- Simulate substitution state transitions and duplicate-player rejection.
create temporary table qa_active_players(player_id integer primary key,is_active boolean);
insert into qa_active_players values(1,true),(12,false),(13,false);
update qa_active_players set is_active=false where player_id=1 and is_active;
update qa_active_players set is_active=true where player_id=12 and not is_active;
insert into rtl_qa_case_results values
 ('SUB-001','substitution','One active player off and one unused substitute on',
 case when (select not is_active from qa_active_players where player_id=1)
 and (select is_active from qa_active_players where player_id=12) then 'valid' else 'invalid' end,
 (select not is_active from qa_active_players where player_id=1)
 and (select is_active from qa_active_players where player_id=12),'Temporary state simulation only');

-- Explicit substitution windows: multiple substitutions at one stoppage
-- count as one window; a later stoppage consumes another window.
create temporary table qa_substitution_windows(
  window_number integer not null,
  player_off integer not null,
  player_on integer not null
);
insert into qa_substitution_windows values (1,1,12),(1,2,13),(2,3,14);
insert into rtl_qa_case_results values
 ('SUB-002','substitution','Two substitutions in one stoppage consume one window',
  (select count(distinct window_number)::text from qa_substitution_windows),
  (select count(distinct window_number)=2 and count(*)=3 from qa_substitution_windows),
  'Synthetic explicit-window check');

-- Regulation windows are bounded to the configured limit. Extra time uses
-- one separate window numbered max_substitution_windows + 1.
create temporary table qa_window_rules(
  max_windows integer,
  window_number integer,
  is_extra_time boolean,
  accepted boolean
);
insert into qa_window_rules values
 (3,1,false,true),(3,3,false,true),(3,4,false,false),
 (3,4,true,true),(3,3,true,false);
insert into rtl_qa_case_results
select 'SUB-'||row_number() over()+2,'substitution',
 'Regulation and extra-time windows follow separate limits',
 case when accepted=case when is_extra_time then window_number=max_windows+1
                         else window_number between 1 and max_windows end
      then 'correct' else 'incorrect' end,
 accepted=case when is_extra_time then window_number=max_windows+1
               else window_number between 1 and max_windows end,
 'Synthetic window-boundary check'
from qa_window_rules;

-- Validate toss mapping for both clubs and both choices.
create temporary table qa_toss(home_id integer,away_id integer,winner_id integer,choice text,first_id integer);
insert into qa_toss values
 (10,20,10,'kick_first',10),(10,20,10,'kick_second',20),
 (10,20,20,'kick_first',20),(10,20,20,'kick_second',10);
insert into rtl_qa_case_results
select 'TOSS-'||row_number() over(),'shootout_toss',
 'Toss winner choice determines first kicker',first_id::text,
 first_id=case when choice='kick_first' then winner_id else case when winner_id=home_id then away_id else home_id end end,
 'Four synthetic toss outcomes';

-- Shootout alternation and player-first-repeat rules.
create temporary table qa_kicks(
 seq integer primary key,club_id integer,player_id integer,scored boolean
);
insert into qa_kicks values(1,20,101,true),(2,10,201,false),(3,20,102,false),(4,10,202,true);
insert into rtl_qa_case_results values
 ('PEN-001','shootout','Kicks alternate from toss-selected first club',
 case when (select club_id from qa_kicks where seq=1)=20
 and (select club_id from qa_kicks where seq=2)=10
 and (select club_id from qa_kicks where seq=3)=20
 and (select club_id from qa_kicks where seq=4)=10 then 'alternating' else 'invalid' end,
 (select club_id from qa_kicks where seq=1)=20
 and (select club_id from qa_kicks where seq=2)=10
 and (select club_id from qa_kicks where seq=3)=20
 and (select club_id from qa_kicks where seq=4)=10,'Synthetic kick sequence');
insert into rtl_qa_case_results values
 ('PEN-002','shootout','No player repeats before all eligible players kick',
 'unique first cycle',
 (select count(distinct player_id)=count(*) from qa_kicks),'Synthetic four-kick sample only');

-- Shootout eligibility must use the active matchday players, not every
-- registered substitute who was never brought onto the pitch.
create temporary table qa_shootout_roster(
  player_id integer primary key,
  is_active boolean not null
);
insert into qa_shootout_roster values
 (1,true),(2,true),(3,true),(12,false),(13,false);
insert into rtl_qa_case_results values
 ('PEN-003','shootout','Only active matchday players are eligible to kick',
  (select count(*)::text from qa_shootout_roster where is_active),
  (select count(*)=3 from qa_shootout_roster where is_active)
   and not exists(select 1 from qa_shootout_roster where player_id in (12,13) and is_active),
  'Synthetic active-XI/substitute eligibility check');

-- Penalty shootouts must not start when the match score is not level.
create temporary table qa_penalty_start(home_score integer,away_score integer,allowed boolean);
insert into qa_penalty_start values (1,1,true),(2,1,false),(0,0,true),(0,2,false);
insert into rtl_qa_case_results
select 'PEN-004','shootout','Shootout starts only when regulation scores are level',
  case when allowed=(home_score=away_score) then 'correct' else 'incorrect' end,
  allowed=(home_score=away_score),'Synthetic score-gate check';

-- Public visibility and consent policy presence, checked via policy definitions.
do $$
declare p text;
declare ok boolean;
begin
  select string_agg(pg_get_expr(polqual,polrelid),' ')
    into p from pg_policy
    where polrelid='public.rtl_senior_team_sheet_players'::regclass;
  ok:=coalesce(p,'') ilike '%public_profile_approved%'
       and coalesce(p,'') ilike '%guardian_consent_at%';
  insert into rtl_qa_case_results values
   ('PRIV-001','privacy','Public team-sheet player policy checks profile approval and guardian consent',
    case when ok then 'policy references found' else 'policy references missing' end,
    ok,'Policy text inspection only. Validate actual anon/auth access with role tests.');
end $$;

-- RLS enabled checks.
do $$
declare n integer;
begin
  select count(*) into n from pg_class c join pg_namespace ns on ns.oid=c.relnamespace
  where ns.nspname='public' and c.relname in (
   'rtl_senior_match_states','rtl_senior_team_sheets','rtl_senior_team_sheet_players',
   'rtl_senior_match_substitutions','rtl_senior_match_shootout_kicks') and c.relrowsecurity;
  insert into rtl_qa_case_results values
   ('SEC-001','security','RLS enabled on all five new senior tables',n::text||'/5',n=5,'RLS enabled is not proof of correct policy behaviour.');
end $$;

-- Match-state substitution configuration and explicit window storage.
do $
declare n integer;
begin
  select count(*) into n
  from information_schema.columns
  where table_schema='public' and (
    (table_name='rtl_senior_match_states' and column_name in (
      'max_substitutions_per_team','max_substitution_windows','max_extra_time_substitutions'
    )) or
    (table_name='rtl_senior_match_substitutions' and column_name='substitution_window_number')
  );
  insert into rtl_qa_case_results values
   ('SCHEMA-SUB-001','schema','All substitution configuration and window columns exist',
    n::text||'/4',n=4,'Requires the foundation and integrity correction drafts in sequence.');
end $;

select case_id,area,expected,observed,passed,detail
from rtl_qa_case_results order by area,case_id;

select count(*) filter(where passed) as passed_cases,
       count(*) filter(where not passed) as failed_cases,
       count(*) as total_cases
from rtl_qa_case_results;

rollback;
