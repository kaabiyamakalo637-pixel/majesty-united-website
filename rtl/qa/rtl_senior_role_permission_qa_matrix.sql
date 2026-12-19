-- RTL Batch 40: senior role-permission matrix and RLS probes.
-- REVIEW / TEST HARNESS ONLY. Run only in a disposable QA database after
-- reviewed senior schema drafts. Never run on existing RTL projects or production.
begin;

create temporary table rtl_role_qa_results(
  case_id text primary key,
  role_name text not null,
  resource text not null,
  expected text not null,
  observed text,
  passed boolean not null default false,
  detail text
) on commit drop;

-- Matrix contract. These are expected access rules to verify with seeded auth
-- identities. The suite does not impersonate users or claim RLS has passed.
create temporary table rtl_role_matrix(
  role_name text, resource text, operation text, expected_allowed boolean,
  rationale text
) on commit drop;

insert into rtl_role_matrix values
('anon','published_fixture','select',true,'Published public fixture data only'),
('anon','unpublished_fixture','select',false,'Unpublished competition data stays private'),
('anon','team_sheet_player_consented','select',true,'Approved public profile with consent'),
('anon','team_sheet_player_no_consent','select',false,'No public player disclosure without consent'),
('anon','team_sheet_write','insert',false,'Anonymous writes prohibited'),
('anon','match_state_write','update',false,'Match state writes use authorised RPC only'),
('club_manager_own','own_team_sheet','select',true,'Own approved organisation'),
('club_manager_own','own_team_sheet','insert',true,'Own club submission'),
('club_manager_own','other_club_team_sheet','select',false,'No cross-club access'),
('club_manager_own','other_fixture_match_state','update',false,'No unrelated fixture control'),
('league_organiser_own','owned_competition_fixture','select',true,'Competition owner scope'),
('league_organiser_own','owned_competition_team_sheet_review','update',true,'Own competition administration'),
('league_organiser_own','foreign_competition_fixture','select',false,'No foreign competition access'),
('league_organiser_own','foreign_competition_team_sheet_review','update',false,'No foreign review'),
('match_official_assigned','assigned_fixture_match_state','select',true,'Assigned fixture only'),
('match_official_assigned','assigned_fixture_event_write','execute',true,'Assigned official match control'),
('match_official_assigned','unassigned_fixture_match_state','select',false,'No unassigned fixture access'),
('match_official_assigned','unassigned_fixture_event_write','execute',false,'No unassigned match control'),
('rtl_staff','any_rtl_fixture','select',true,'Global RTL operational scope'),
('rtl_staff','any_rtl_team_sheet_review','update',true,'Global RTL operational scope'),
('main_admin','any_rtl_fixture','select',true,'Global administration'),
('main_admin','any_rtl_team_sheet_review','update',true,'Global administration');

insert into rtl_role_qa_results(case_id,role_name,resource,expected,observed,passed,detail)
select 'MATRIX-'||row_number() over(order by role_name,resource,operation),
 role_name,resource,
 case when expected_allowed then 'allowed' else 'denied' end,
 'NOT RUN',false,
 'Expected operation: '||operation||'. '||rationale
from rtl_role_matrix;

-- Catalog probes: identify policies and RLS enablement. These do not prove
-- effective access because policies must be exercised as real JWT roles.
do $$
declare t text;
declare rls boolean;
declare pol_count integer;
begin
  foreach t in array array[
    'rtl_senior_match_states','rtl_senior_team_sheets',
    'rtl_senior_team_sheet_players','rtl_senior_match_substitutions',
    'rtl_senior_match_shootout_kicks'
  ] loop
    select c.relrowsecurity into rls
    from pg_class c join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relname=t;
    select count(*) into pol_count from pg_policy p
    join pg_class c on c.oid=p.polrelid join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relname=t;
    insert into rtl_role_qa_results values(
      'CATALOG-'||t,'catalog',t,'RLS enabled and at least one policy',
      'RLS='||coalesce(rls::text,'missing')||', policies='||pol_count::text,
      coalesce(rls,false) and pol_count>0,
      'Catalog check only, not a role-based access test.'
    );
  end loop;
end $$;

-- Inspect SECURITY DEFINER views. Record each view's security_invoker option,
-- grants and definition for manual data-minimisation review.
create temporary table rtl_view_security_inventory(
  schema_name text,view_name text,security_invoker boolean,
  anon_select boolean,authenticated_select boolean,definition text
) on commit drop;

insert into rtl_view_security_inventory
select n.nspname,c.relname,
 coalesce((select option_value::boolean from pg_options_to_table(c.reloptions)
           where option_name='security_invoker'),false),
 has_table_privilege('anon',c.oid,'select'),
 has_table_privilege('authenticated',c.oid,'select'),
 pg_get_viewdef(c.oid,true)
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where c.relkind='v' and n.nspname in ('public','rtl_app')
  and (
    pg_get_viewdef(c.oid,true) ilike '%rtl_senior_players%'
    or c.relname in ('rtl_public_player_profiles','rtl_public_senior_clubs',
      'rtl_senior_player_statistics','rtl_senior_standings',
      'rtl_youth_player_statistics','rtl_youth_standings','league_standings')
  );

insert into rtl_role_qa_results
select 'VIEW-'||schema_name||'.'||view_name,'view_audit',schema_name||'.'||view_name,
 'Reviewed and classified', 'security_invoker='||security_invoker::text||
 ', anon_select='||anon_select::text||', authenticated_select='||authenticated_select::text,
 false,'Manual review required. Definition is captured in rtl_view_security_inventory. SECURITY DEFINER is not automatically a vulnerability if predicates are complete and tested.'
from rtl_view_security_inventory;

-- Trigger helper EXECUTE inventory after Batch 39 draft.
create temporary table rtl_trigger_grant_inventory(
  function_name text, anon_execute boolean, authenticated_execute boolean,
  attached_trigger_count integer
) on commit drop;

insert into rtl_trigger_grant_inventory
select p.oid::regprocedure::text,
 has_function_privilege('anon',p.oid,'execute'),
 has_function_privilege('authenticated',p.oid,'execute'),
 (select count(*) from pg_trigger t where t.tgfoid=p.oid and not t.tgisinternal)
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public' and p.proname in (
 'rtl_assign_organization_code','rtl_assign_player_code',
 'rtl_audit_player_record_changes','rtl_guard_matchday_team_sheet_review',
 'rtl_guard_senior_official_update','rtl_guard_youth_official_update',
 'rtl_reset_matchday_review_on_selection_change','rtl_validate_matchday_selection'
);

select * from rtl_role_qa_results order by role_name,case_id;
select * from rtl_view_security_inventory order by schema_name,view_name;
select * from rtl_trigger_grant_inventory order by function_name;

select count(*) filter(where passed) as catalog_checks_passed,
       count(*) filter(where not passed) as role_cases_pending_or_failed,
       count(*) as total_cases
from rtl_role_qa_results;

rollback;

-- Operator execution protocol:
-- 1. Seed distinct auth users and staff assignments for each role.
-- 2. Set request.jwt.claim.sub and request.jwt.claim.role for each test identity.
-- 3. Execute SELECT/INSERT/UPDATE/RPC calls and record actual outcomes.
-- 4. Never treat a missing test identity or SQL error as a successful denial.
-- 5. Repeat tests for both owned and foreign organisation/competition fixtures.
-- 6. Re-run after every RLS, grant, helper or view-security change.
