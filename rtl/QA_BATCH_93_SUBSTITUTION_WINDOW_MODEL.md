# RTL Batch 93: Substitution Window Model and QA Contract

Date: 2026-12-19
Branch: `qa/rtl-tournament-simulation-2026-12-19`

## Scope

Completed the substitution-window model as part of the senior match operations draft. Updated the correction migration and runtime QA harness together. No Supabase SQL was executed.

## Implementation committed

Updated `rtl/qa/migrations/20261219_senior_match_integrity_corrections_draft.sql`.

- Added `substitution_window_number` to substitution history, constrained to 1..11.
- Added explicit `p_window_number` to the substitution RPC.
- Regulation-time windows use 1 through the configured `max_substitution_windows`.
- The extra-time allowance uses a separate window, numbered `max_substitution_windows + 1`.
- Multiple substitutions at the same stoppage share a window number and count as one window.
- Reusing a previously used regulation window is allowed.
- A new regulation window is rejected after the configured number of windows is consumed.
- Extra-time substitutions must use the dedicated extra-time window and remain subject to the extra-time substitution count.
- Added minute and added-time validation.
- Updated EXECUTE grants and revokes to the new eight-argument RPC signature.

Commit: `44d50fb3d521336d779454338bf509b94bad3615`

## QA harness update

Added synthetic checks for:
- Multiple substitutions in one stoppage count as one window.
- Regulation-time window bounds.
- Separate extra-time window.
- Updated eight-argument RPC signature.

Commit: `9f0eda9aa4835507e183e4e5bac3fae7c4771af3`

## Static verification

Re-fetched both changed files from GitHub. All 13 source checks passed:
- Column and range constraint present.
- RPC parameter and signature match.
- Regulation window counting uses distinct window identifiers.
- Extra-time window is separate.
- Previously used window can accept further substitutions.
- Updated EXECUTE revoke/grant signatures match.
- QA harness contains new cases.
- Dollar delimiters are balanced.
- No malformed single-dollar opener remains.

## Important remaining limitations

- Static checks are not PostgreSQL parsing or execution.
- The new `substitution_window_number` column is part of the draft chain only. It is not installed in staging.
- The UI does not yet supply or manage explicit substitution-window identifiers.
- Runtime tests still need to verify concurrent requests, retries, window limits, player active-state changes, and extra-time behaviour.
- The full migration chain still requires a disposable PostgreSQL 17 runtime.
- No database branch or paid service was created.

## Status

- Substitution-window design: IMPLEMENTED IN DRAFT.
- Source checks: PASSED.
- SQL parser/runtime: NOT TESTED.
- RLS/JWT and concurrency: NOT TESTED.
- Senior app integration: NOT IMPLEMENTED.
- Staging and production: UNCHANGED.

## Next batch

Review the entire senior migration chain for remaining function signature, schema dependency, policy and index mismatches. Then prepare the disposable PostgreSQL 17 validation route before changing the application interface.
