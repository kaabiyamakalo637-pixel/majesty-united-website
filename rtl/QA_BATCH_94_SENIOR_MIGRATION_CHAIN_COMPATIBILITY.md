# RTL Batch 94: Senior Migration Chain Compatibility Audit

Date: 2026-12-19
Branch: `qa/rtl-tournament-simulation-2026-12-19`

## Scope

Audited the five senior/URR STAFFS draft migrations and the senior runtime QA harness as one ordered migration chain. Re-fetched the changed files from GitHub after updates. This was source-level review only.

## Defects found and corrected

### 1. Substitution configuration columns missing

The substitution RPC referenced three match-state fields that the foundation draft did not define:
- `max_substitutions_per_team`
- `max_substitution_windows`
- `max_extra_time_substitutions`

Added all three to `rtl_senior_match_states` with defaults of 5, 3 and 1, plus range constraints.

Commit: `783e24b0a1d44dbd432d6323037ba89685358d53`

### 2. Trigger schema creation order

The integrity-correction migration created a trigger function in `rtl_private` before the later URR STAFFS migration created the schema.

Added idempotent schema creation and restricted schema privileges before the trigger function definition.

Commit: `4ec9eb9164ffc6f1eac0625f1d1ff38cea8a89e0`

### 3. SECURITY DEFINER search path

The legacy scope-hardening draft retained `search_path = public, pg_temp` on three SECURITY DEFINER trigger functions.

Changed all three to an empty search path. The migration already uses schema-qualified table references.

Commit: `a82057974f65d1781b737e24b2a02b36d1c1d169`

### 4. Harness schema coverage

Added a runtime catalog check for the four required substitution configuration/window columns.

Commit: `e706330277bcabbd435ce634e1b0bdabe056df18`

## Static verification

All 13 checks passed after re-fetching the files:
- Foundation defines all substitution limits referenced by the RPC.
- Substitution window field and RPC argument align.
- RPC signatures align across correction, hardening and harness files.
- Private schema exists before its trigger function is created.
- SECURITY DEFINER functions use empty search paths.
- No remaining `public, pg_temp` search path in the five migrations.
- Harness checks the new schema fields.
- Dollar delimiters are balanced.
- Migration transaction markers are balanced.
- Runtime harness ends with rollback.

## Status

- Migration-chain source compatibility: IMPROVED, static checks passed.
- PostgreSQL parser: NOT TESTED.
- PostgreSQL 17 runtime: NOT TESTED.
- RLS/JWT role simulations: NOT TESTED.
- Concurrency and match-operation behaviour: NOT TESTED.
- App/UI integration: PENDING.
- Supabase staging: UNCHANGED.
- Production: UNCHANGED.

## Important boundary

These files remain draft migrations. Static checks do not prove that the chain applies successfully to the real schema. The next gate is a disposable PostgreSQL 17 environment with the required baseline schema and roles. No new paid Supabase branch was created.

## Next batch

Continue with a dependency and schema-contract review against the current staging catalog, using read-only inspection only. Resolve remaining baseline prerequisites before attempting any database execution.
