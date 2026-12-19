-- RTL Batch 42: storage path and trigger EXECUTE remediation draft.
-- REVIEW ONLY. Do not execute on either existing RTL database.
-- Apply only in disposable QA after confirming release app role tests.

begin;

-- 1. Restrict crest object UPDATE destination to the same ownership rule
-- used to authorise the source object. The existing policy's WITH CHECK
-- validates only bucket_id, which does not constrain the destination folder.
alter policy rtl_team_crests_authorized_update
on storage.objects
using (
  bucket_id = 'rtl-team-crests'
  and (
    exists (
      select 1
      from public.rtl_teams t
      join public.rtl_staff_assignments a
        on a.organization_id = t.organization_id
      where t.id::text = (storage.foldername(objects.name))[1]
        and a.user_id = auth.uid()
        and a.is_active = true
        and a.role = 'club_manager'::public.rtl_staff_role
    )
    or exists (
      select 1
      from public.rtl_staff_assignments a
      where a.user_id = auth.uid()
        and a.is_active = true
        and a.role = any(array[
          'main_admin'::public.rtl_staff_role,
          'rtl_staff'::public.rtl_staff_role
        ])
    )
  )
)
with check (
  bucket_id = 'rtl-team-crests'
  and (
    exists (
      select 1
      from public.rtl_teams t
      join public.rtl_staff_assignments a
        on a.organization_id = t.organization_id
      where t.id::text = (storage.foldername(objects.name))[1]
        and a.user_id = auth.uid()
        and a.is_active = true
        and a.role = 'club_manager'::public.rtl_staff_role
    )
    or exists (
      select 1
      from public.rtl_staff_assignments a
      where a.user_id = auth.uid()
        and a.is_active = true
        and a.role = any(array[
          'main_admin'::public.rtl_staff_role,
          'rtl_staff'::public.rtl_staff_role
        ])
    )
  )
);

-- 2. Trigger-only helpers verified in staging as SECURITY DEFINER and
-- attached to the named triggers. Remove direct EXECUTE grants from API roles.
-- Trigger execution continues through the trigger binding. Verify in disposable
-- QA and run a real insert/update trigger regression before approval.
revoke execute on function public.rtl_assign_organization_code()
  from anon, authenticated;
revoke execute on function public.rtl_assign_player_code()
  from anon, authenticated;
revoke execute on function public.rtl_audit_player_record_changes()
  from anon, authenticated;
revoke execute on function public.rtl_guard_matchday_team_sheet_review()
  from anon, authenticated;
revoke execute on function public.rtl_guard_senior_official_update()
  from anon, authenticated;
revoke execute on function public.rtl_guard_youth_official_update()
  from anon, authenticated;
revoke execute on function public.rtl_reset_matchday_review_on_selection_change()
  from anon, authenticated;
revoke execute on function public.rtl_validate_matchday_selection()
  from anon, authenticated;
revoke execute on function rtl_app.generate_player_id()
  from anon, authenticated;

-- Intentionally retained:
-- public.rtl_team_is_public(uuid): not a trigger; public boolean helper.
-- rtl_app.current_user_role(): not a trigger; authenticated role helper.
-- Reassess their grants separately after API callsite and behaviour tests.

-- 3. Verify effective grants and policy definition after applying in QA.
select p.oid::regprocedure::text as function_signature,
       has_function_privilege('anon',p.oid,'execute') as anon_execute,
       has_function_privilege('authenticated',p.oid,'execute') as authenticated_execute
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where (n.nspname='public' and p.proname in (
 'rtl_assign_organization_code','rtl_assign_player_code',
 'rtl_audit_player_record_changes','rtl_guard_matchday_team_sheet_review',
 'rtl_guard_senior_official_update','rtl_guard_youth_official_update',
 'rtl_reset_matchday_review_on_selection_change','rtl_validate_matchday_selection'))
 or (n.nspname='rtl_app' and p.proname='generate_player_id')
order by function_signature;

select policyname,cmd,qual,with_check
from pg_policies
where schemaname='storage' and tablename='objects'
  and policyname='rtl_team_crests_authorized_update';

-- QA only: rollback after inspection and tests.
rollback;
