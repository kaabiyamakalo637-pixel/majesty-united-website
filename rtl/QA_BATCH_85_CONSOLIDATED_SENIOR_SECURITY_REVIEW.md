# RTL QA Batch 85: Consolidated Senior Security and Ownership Review

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19

## Work completed in this batch
Reviewed existing senior RLS policy composition, helper function grants, security advisor findings, senior public views, and cross-table integrity dependencies. Added two reusable QA scripts.

## Key findings

### 1. Policy composition
Existing policies are permissive unless declared otherwise. Policies for the same role and command combine with OR.
- Main Admin / RTL Staff global policies remain independent.
- Assigned official policies remain separate.
- The new URR STAFFS policies add competition-scoped access.
- Public senior club application insert remains a separate policy limited to pending submissions.
- Public fixture/event read policies remain publication/status constrained.

This is the intended high-level composition, but actual role/JWT execution remains untested. In particular, UPDATE requires a matching SELECT policy. The new URR STAFFS ALL policies supply that path for assigned scope, but only runtime tests prove the effective result.

### 2. Ownership
URR Third Division remains owner_organization_id NULL. URR STAFFS is represented by a dedicated group/assignment model, not by attaching a generic league organiser or academy. No organisation ownership has been fabricated or changed.

### 3. Existing security advisor findings
The live staging security advisor reported:
- Seven SECURITY DEFINER views in public/rtl_app, including rtl_senior_standings, rtl_senior_player_statistics and rtl_public_senior_clubs.
- Eleven SECURITY DEFINER functions executable by anon.
- Thirty-four SECURITY DEFINER functions executable by authenticated.
- Two RLS-enabled tables without policies.
- Leaked password protection disabled.

These are existing project-wide findings, not introduced by the URR STAFFS draft. No broad permission or view changes were made because they could affect current RTL functionality. The senior public views have SELECT grants for anon and authenticated. They filter published competitions and approved club/player data; nevertheless, they need a separate reviewed security_invoker / access-control remediation before launch.

### 4. Cross-table integrity
Batch 84 trigger drafts now validate:
- Fixture home/away clubs match fixture competition.
- Event club belongs to fixture.
- Event primary player belongs to event club.
- Event related player belongs to one of the fixture clubs.
- Appearance club belongs to fixture and player belongs to appearance club.

Added read-only preflight queries to identify any existing rows that would fail these new guards. No legacy rows were modified.

## New QA files
- rtl/qa/rtl_urr_staffs_integrity_preflight.sql
  Commit: 219f70a6244e657a18353cde22e05b49d7517c66
- rtl/qa/rtl_urr_staffs_policy_composition_matrix.sql
  Commit: f82b7665a889a6187c9b528441e4583fff1e3eae
- Batch report commit: pending creation below.

## Status
- Existing policy and helper inspection: complete.
- Advisor scan: complete.
- Ownership model review: complete.
- Preflight and policy test scripts: committed.
- SQL execution / PostgreSQL parser: pending.
- JWT/RLS simulation: pending.
- Public view security remediation: pending separate review.
- Current-auth UI integration: pending.
- Existing staging and production: unchanged.

## Launch risk
Do not mark the senior module launch-ready yet. The broad SECURITY DEFINER view/function advisor findings require triage, and the new RLS/trigger migration still lacks isolated runtime tests. These risks must be resolved without indiscriminately revoking existing functions or breaking current app workflows.
