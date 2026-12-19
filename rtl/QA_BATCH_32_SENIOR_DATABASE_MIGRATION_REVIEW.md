# RTL Batch 32: Senior Database Migration Draft and Rollback Review

Status: draft created and committed for review. Not executed.
Target database for future testing: isolated QA clone only.
Existing modern staging project: rmftoabjghnhqmueyvos. No writes performed.
Restored legacy project: vjzoxzcezkowxtbbcncx. No writes performed.

## 1. Catalog checks completed

Read-only inspection confirmed:
- Existing role enum values: main_admin, rtl_staff, match_official, club_manager, league_organiser.
- Existing review enum values: pending, approved, rejected, suspended.
- Existing helper functions: rtl_is_competition_manager(), rtl_is_assigned_senior_official(uuid), rtl_is_club_manager_for(uuid), rtl_is_league_organiser_for_organization(uuid), rtl_can_manage_competition(uuid).
- Current senior policies provide global manager and assigned-official access. Club-manager and league-organiser senior scoping is incomplete.
- Senior fixture lifecycle CHECK currently excludes pause, normal-time end, extra-time phases and penalties.
- Senior events do not yet have client_event_id.
- Senior appearances have unique fixture/player but do not model team-sheet submission or publication.
- No modern senior shootout or substitution tables were found.

## 2. Draft files

- rtl/qa/migrations/20261219_senior_match_foundation_draft.sql
- rtl/qa/migrations/20261219_senior_match_foundation_rollback_draft.sql

Forward draft adds:
- Senior match-state table separate from fixture lifecycle.
- Dedicated senior team-sheet parent and player rows.
- Substitution history table.
- Shootout kick table with unique sequence and player-round keys.
- Event idempotency key and partial unique index.
- Scoped helper functions and RLS policies for the new objects.
- No direct writes to match state, substitution or shootout tables. Those must use transactional RPCs.

Rollback draft removes only the new objects and event idempotency column/index. It does not drop or rewrite existing senior records.

## 3. Review issues found before execution

This is not deployment-ready. The SQL intentionally leaves write RPCs for a subsequent migration:
- Match-state transition RPC with row lock and optimistic state_version.
- Team-sheet submit/review RPC with exactly 11 starters and cross-team duplicate player checks.
- Substitution RPC validating active outgoing and bench incoming players.
- Event RPC inserting idempotently and updating score exactly once.
- Shootout RPC validating alternating order, eligibility, repeat-round order and mathematical completion.

Additional review:
- Public team-sheet player policy must include player public-profile approval and guardian-consent conditions where applicable.
- Public substitution and shootout visibility needs privacy review.
- Trigger/constraint enforcement must prevent a player being inserted under a sheet for a different club.
- Team-sheet review policy must prevent club managers from self-approving or altering review metadata.
- Competition ownership and organisation helper functions must be validated under real authenticated roles.
- Function grants and SECURITY DEFINER search_path need security review.
- Add concurrency tests for simultaneous approvals, duplicate event retries and shootout kicks.
- Add trigger guards for fixture lifecycle and team-sheet status transitions.

## 4. Safety and preservation

No migration was executed. No DDL was sent to Supabase. No production or staging data changed. No legacy senior history was touched.

The forward SQL and rollback are review artifacts only. They must be tested on an isolated QA database before any application implementation relies on them.

## 5. Batch 32 result

Completed:
- Re-inspected modern senior roles, RLS policies, indexes and helper functions.
- Prepared additive senior schema migration draft.
- Prepared matching rollback draft.
- Documented outstanding transactional RPC and privacy/security gaps.
- Committed files to QA branch and verified retrieval.

Pending:
- SQL syntax and dependency review in disposable QA database.
- Transactional RPC migration.
- RLS negative tests.
- Data integrity and concurrency tests.
- Approval before any application.

Launch status: senior match integration remains uncertified.
