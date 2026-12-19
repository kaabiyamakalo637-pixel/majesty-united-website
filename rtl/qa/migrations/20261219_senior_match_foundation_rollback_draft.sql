-- RTL Batch 32 rollback draft. REVIEW ONLY. Never execute before confirming
-- the forward migration was applied to an isolated QA database and checking
-- whether any QA records need export. This removes only Batch 32 objects.

begin;

drop policy if exists senior_shootout_public_read on public.rtl_senior_match_shootout_kicks;
drop policy if exists senior_shootout_official_read on public.rtl_senior_match_shootout_kicks;
drop policy if exists senior_substitutions_public_read on public.rtl_senior_match_substitutions;
drop policy if exists senior_substitutions_official_read on public.rtl_senior_match_substitutions;
drop policy if exists senior_team_sheet_players_club_write on public.rtl_senior_team_sheet_players;
drop policy if exists senior_team_sheet_players_public_read on public.rtl_senior_team_sheet_players;
drop policy if exists senior_team_sheet_players_scope_read on public.rtl_senior_team_sheet_players;
drop policy if exists senior_team_sheets_staff_review on public.rtl_senior_team_sheets;
drop policy if exists senior_team_sheets_club_update on public.rtl_senior_team_sheets;
drop policy if exists senior_team_sheets_club_submit on public.rtl_senior_team_sheets;
drop policy if exists senior_team_sheets_public_read on public.rtl_senior_team_sheets;
drop policy if exists senior_team_sheets_scope_read on public.rtl_senior_team_sheets;
drop policy if exists senior_match_states_public_read on public.rtl_senior_match_states;
drop policy if exists senior_match_states_staff_read on public.rtl_senior_match_states;

drop table if exists public.rtl_senior_match_shootout_kicks;
drop table if exists public.rtl_senior_match_substitutions;
drop table if exists public.rtl_senior_team_sheet_players;
drop table if exists public.rtl_senior_team_sheets;
drop table if exists public.rtl_senior_match_states;

drop index if exists public.rtl_senior_events_client_event_uidx;
alter table public.rtl_senior_match_events drop column if exists client_event_id;

drop function if exists public.rtl_senior_can_control_fixture(uuid);
drop function if exists public.rtl_senior_can_manage_club(uuid);
drop function if exists public.rtl_senior_can_manage_fixture(uuid);

commit;
