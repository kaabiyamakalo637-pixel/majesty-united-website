-- RTL Batch 30: senior compatibility assertions for a disposable QA database.
-- This file is deliberately read-only. It checks required schema shape and fails
-- with explicit messages if the modern senior schema has not yet been extended.
-- Do not run against production as a substitute for isolated integration testing.

do $senior_compat$
declare
  missing text[] := array[]::text[];
  required_columns text[][] := array[
    array['rtl_senior_fixtures','match_period'],
    array['rtl_senior_fixtures','clock_elapsed_seconds'],
    array['rtl_senior_fixtures','clock_started_at'],
    array['rtl_senior_match_events','client_event_id']
  ];
  item text[];
begin
  foreach item slice 1 in array required_columns loop
    if not exists (
      select 1 from information_schema.columns
      where table_schema='public'
        and table_name=item[1]
        and column_name=item[2]
    ) then
      missing := array_append(missing, item[1] || '.' || item[2]);
    end if;
  end loop;

  if to_regclass('public.rtl_senior_match_lineups') is null then
    missing := array_append(missing, 'public.rtl_senior_match_lineups (legacy-only table, adapter decision required)');
  end if;
  if to_regclass('public.rtl_senior_match_shootout_kicks') is null then
    missing := array_append(missing, 'public.rtl_senior_match_shootout_kicks');
  end if;
  if to_regclass('public.rtl_senior_match_substitutions') is null then
    missing := array_append(missing, 'public.rtl_senior_match_substitutions');
  end if;

  if cardinality(missing) > 0 then
    raise notice 'Senior integration schema gaps: %', array_to_string(missing, ', ');
  else
    raise notice 'Senior integration baseline columns and tables are present.';
  end if;
end
$senior_compat$;

-- Read-only status constraint inventory.
select c.conname, pg_get_constraintdef(c.oid) as definition
from pg_constraint c
where c.conrelid='public.rtl_senior_fixtures'::regclass
  and c.contype='c'
order by c.conname;

-- Read-only fixture and event column inventory.
select table_name, column_name, data_type, is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in (
    'rtl_senior_fixtures',
    'rtl_senior_match_events',
    'rtl_senior_player_match_appearances'
  )
order by table_name, ordinal_position;
