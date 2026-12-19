# RTL Batch 42: Storage and Trigger Grant Remediation Draft

## Live staging evidence

Read-only inspection of newer staging project rmftoabjghnhqmueyvos confirmed:

### Storage buckets
- rtl-player-photos: private.
- rtl-team-crests: public.

### Player photo access
- Player photo objects are stored in a private bucket.
- Authenticated Club Managers have read/upload/update/delete policies scoped by organisation UUID in the first folder.
- RTL Staff have read/upload/delete policies.
- Release HTML creates a signed URL for player-photo editing, not a public URL.
- Public player profile view returns player_photo_path. The private bucket prevents anonymous direct retrieval unless another signed URL or proxy is exposed. The public view alone does not grant Storage access.
- Public profile photo presentation remains unverified. Confirm public pages do not assume a private path is directly loadable.

### Team crest access
- Public read policy exists for rtl-team-crests.
- Club Manager upload/update policies use the team UUID as the first object path segment and validate active club-manager assignment against the team's organisation.
- Main Admin and RTL Staff are allowed.
- Finding: the current UPDATE policy USING expression validates source ownership, but WITH CHECK validates only bucket_id. A Club Manager who can update an object may therefore attempt to move/rename its destination into another team's folder. The destination must pass the same ownership test.

## Trigger function grants

Live catalog inspection confirmed all eight public helper functions are SECURITY DEFINER, have anon and authenticated EXECUTE, and are attached to named triggers:
- rtl_assign_organization_code()
- rtl_assign_player_code()
- rtl_audit_player_record_changes()
- rtl_guard_matchday_team_sheet_review()
- rtl_guard_senior_official_update()
- rtl_guard_youth_official_update()
- rtl_reset_matchday_review_on_selection_change()
- rtl_validate_matchday_selection()

rtl_app.generate_player_id() is also SECURITY DEFINER, executable by anon/authenticated and attached to assign_rtl_player_id.

The remediation draft revokes direct API-role EXECUTE on these trigger-only helpers. It retains public.rtl_team_is_public(uuid) and rtl_app.current_user_role() because neither is a trigger helper and each needs separate callsite/behaviour review.

## Files
- SQL draft: rtl/qa/migrations/20261219_storage_trigger_grant_remediation_draft.sql
- This report: rtl/QA_BATCH_42_STORAGE_TRIGGER_SECURITY_REVIEW.md

## Validation status

Completed:
- Read-only bucket inventory.
- Read-only Storage object policy inventory.
- Read-only trigger signature, SECURITY DEFINER, grant and trigger attachment inventory.
- Release HTML search for private photo signed URL and public crest URL usage.
- SQL draft created and committed.

Pending:
- No policy/grant SQL executed.
- No signed-in role tests for cross-team object move/rename.
- No upload/download/delete tests.
- No trigger regression tests after EXECUTE revocation.
- No Supabase linter rerun.
- No production deployment.

This is a remediation draft, not a security fix yet. Run only in disposable QA after role identities and test objects are seeded.
