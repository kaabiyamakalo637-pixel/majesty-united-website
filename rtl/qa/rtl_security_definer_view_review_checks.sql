-- RTL Batch 41: view definition and public-statistics QA probes.
-- Read-only, no DDL/DML. Run against a disposable QA database or staging read-only session.
-- This query documents view metadata and checks available source fixture status distributions.

select n.nspname as schema_name,c.relname as view_name,
       coalesce((select option_value::boolean from pg_options_to_table(c.reloptions)
                 where option_name='security_invoker'),false) as security_invoker,
       c.reloptions,
       has_table_privilege('anon',c.oid,'select') as anon_select,
       has_table_privilege('authenticated',c.oid,'select') as authenticated_select
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where c.relkind='v' and (
 (n.nspname='public' and c.relname in (
 'rtl_public_player_profiles','rtl_public_senior_clubs','rtl_senior_player_statistics',
 'rtl_senior_standings','rtl_youth_player_statistics','rtl_youth_standings'))
 or (n.nspname='rtl_app' and c.relname='league_standings')
)
order by n.nspname,c.relname;

-- Youth statistics source fixture state distribution.
select f.status, (f.published_at is not null) as published,
       count(*) as fixture_count
from public.rtl_fixtures f
group by f.status,(f.published_at is not null)
order by f.status,published;

-- Senior statistics source fixture state distribution.
select f.status,count(*) as fixture_count
from public.rtl_senior_fixtures f
group by f.status
order by f.status;

-- Public profile consent / approval distribution.
select p.registration_status,p.public_profile_approved,
       (p.guardian_consent_at is not null) as has_guardian_consent,
       count(*) as player_count
from public.rtl_players p
group by p.registration_status,p.public_profile_approved,(p.guardian_consent_at is not null)
order by p.registration_status,p.public_profile_approved,has_guardian_consent;

-- Storage policies are intentionally not inferred from view definitions.
-- Inspect storage.objects policies and bucket public flags separately before
-- deciding whether player_photo_path is publicly retrievable.
