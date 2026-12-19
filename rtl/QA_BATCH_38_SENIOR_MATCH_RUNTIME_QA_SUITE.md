# RTL Batch 38: Senior Match Runtime QA Suite

Status: Harness committed for isolated QA. Not executed.

## Coverage
- Required senior tables and RPC signatures.
- Idempotency, substitution-window and shootout indexes.
- Team sheet structural checks.
- Starting player and substitute active-state simulation.
- All four toss winner/choice combinations.
- Shootout alternating sequence and initial unique kicker sample.
- Public player-consent policy text inspection.
- RLS enabled checks across the five new senior tables.

## Test classification
The SQL contains catalog checks and transaction-local synthetic simulations. It does not yet execute every RPC against a fully seeded disposable fixture. It is not an end-to-end integration test and does not prove concurrency or role access.

## Execution safety
The script begins a transaction and ends with ROLLBACK. It must run only in a disposable QA PostgreSQL database after the reviewed schema patches are applied in dependency order. It must never run on either existing RTL Supabase project or production.

## Outstanding test gates
1. Seed a complete disposable fixture with two clubs, approved senior players, staff roles and auth identities.
2. Execute each RPC as anon, club manager, league organiser, match official, RTL Staff and Main Admin.
3. Run concurrent identical/different event and substitution requests.
4. Verify match clock pause/resume, stale state versions, full-time retry.
5. Verify team sheet review and cross-club player rejection.
6. Verify shootout early clinch, paired sudden death, reduced eligible kicker lists and no repeat before all eligible players kick.
7. Verify public visibility and consent with real anon/authenticated roles.
8. Add mobile UI integration and browser regression tests.

No Supabase project was modified. No application source changed. No production deployment.
