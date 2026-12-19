-- RTL Batch 86: senior public-data and legacy event compatibility regression matrix.
-- Review-only assertions for execution in an isolated database with disposable identities.

-- Event semantics confirmed against the historical URRFA UI:
-- club_id is the selected team/player's club.
-- own_goal reverses the credited score in the UI, but player_id remains the player
-- who committed the own goal. Therefore player_id must belong to club_id.
-- related_player_id is optional and must belong to either fixture participant.
-- Event table club_id is NOT NULL. player_id and related_player_id are nullable.
-- Current accepted event types include goal, own_goal, penalty_goal, yellow_card,
-- red_card, second_yellow, substitution and penalty_missed.

-- Public senior data checks:
-- 1. Anonymous users see only approved clubs in published competitions through
--    rtl_public_senior_clubs.
-- 2. Anonymous users see senior player statistics only when player status is approved,
--    club status is approved, competition is published, public_profile_approved=true,
--    and guardian_consent_at is not null.
-- 3. No direct anonymous SELECT policy exists on rtl_senior_players.
-- 4. Anonymous fixture access is limited to published competitions and the existing
--    public fixture status allowlist.
-- 5. Anonymous event access is limited to published competitions and live/half_time/
--    completed fixtures.
-- 6. Public standings aggregate completed fixtures only.
-- 7. Do not expose contact_person, contact_phone, contact_email, date_of_birth,
--    registration_number or guardian data through public senior views.

-- Legacy event write checks:
-- 8. own_goal player belongs to event club, not the club receiving the credited goal.
-- 9. penalty_goal is treated as a scoring event by the historical senior UI.
-- 10. A playerless event is valid when club_id is a fixture participant.
-- 11. An event with player_id must reference a player from club_id.
-- 12. Related player, when supplied, belongs to one of the fixture participants.

-- SECURITY DEFINER views:
-- Existing advisor findings are not resolved by this matrix.
-- Before converting views to security_invoker, verify all required underlying SELECT
-- grants and RLS policies for anon/authenticated. Do not change view security in-place
-- without a compatibility test because current public pages depend on these views.
