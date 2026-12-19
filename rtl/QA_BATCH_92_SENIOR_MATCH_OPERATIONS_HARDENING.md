# RTL Batch 92: Senior Match Operations Hardening

Date: 2026-12-19
Branch: `qa/rtl-tournament-simulation-2026-12-19`

## Work completed

This batch reviewed and updated the senior match foundation, RPC draft, integrity-correction draft and runtime QA harness together.

### 1. Privileged SQL hardening

- Changed the five SECURITY DEFINER functions in the senior RPC draft to an empty search_path.
- Kept schema references explicit.
- Moved the team-sheet player/club trigger guard into the non-exposed `rtl_private` schema.
- Revoked direct execution of the trigger function from PUBLIC, anon and authenticated.
- Added explicit authenticated-only EXECUTE grants for the correction migration's senior match RPCs.
- Preserved the foundation helper's authenticated-only execution and public/anon revokes.

### 2. Match and shootout integrity

- Added a fixture-row lock to the match transition path to serialize match state transitions against fixture-level event writes.
- Prevented a penalty shootout from starting unless the regulation score is level.
- Changed shootout eligibility to use active players on the approved matchday sheet. Unused bench players and substituted-off players are excluded.
- Kept the persisted toss choice as the source of the first-kicking club.
- Added a fixture/club/period index for substitution limit queries.

### 3. SQL delimiter defects found and corrected

The review found two malformed dollar-quote openers:
- Senior team-sheet player trigger function used `as $` with a `$$;` closing delimiter.
- Runtime QA harness used `do $` with a `end $$;` closing delimiter.

Both were corrected and re-fetched from GitHub.

### 4. Runtime QA harness updates

- Corrected the expected substitution index name.
- Added a synthetic active-player shootout eligibility check.
- Added a synthetic score-level gate check for shootout start.

## Static verification

All 14 source checks passed after re-fetching the changed files:
- Empty search_path checks.
- SECURITY DEFINER EXECUTE scope checks.
- Public lineup consent checks.
- Private trigger guard and revokes.
- Active shootout roster checks.
- Level-score shootout gate.
- Fixture locking presence.
- RPC grants.
- Runtime harness index and added cases.
- Balanced dollar delimiters and no remaining single-dollar openers.

This is source-level static verification only. It is not PostgreSQL parser or runtime execution.

## Remaining release blockers

- No PostgreSQL server, Docker engine, psql or SQL parser is available in the current execution environment. Full migration-chain parsing and execution remain untested.
- The complete shootout workflow still requires runtime tests for equal active rosters, toss order, five-kick clinch, sudden death, duplicate retries and concurrent kicks.
- Substitution-window counting needs a football-rules review. The current draft counts distinct period codes, which does not represent multiple stoppage windows within each half.
- The complete team-sheet approval, player eligibility and RLS/JWT matrix still requires execution in a disposable PostgreSQL 17 environment.
- Browser/mobile integration and public live-match behavior remain untested.

## Safety

- No Supabase DDL or DML executed.
- No staging data or schema changed.
- No paid Supabase branch created.
- No production deployment performed or approved.

## Status

- Draft source hardening: COMMITTED.
- Static source checks: PASSED.
- PostgreSQL parser/runtime: NOT TESTED.
- JWT/RLS/concurrency tests: NOT TESTED.
- Senior app integration: NOT IMPLEMENTED.
- Production readiness: NOT ESTABLISHED.

## Next batch

Resolve the substitution-window model and finish the shootout/approval runtime test plan. Then validate the full migration chain in a disposable PostgreSQL 17 environment before app integration.
