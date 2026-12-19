# RTL Batch 68: Source Baseline Reconciliation and Bootstrap Compatibility Gate

Date: 19 December 2026
Branch: qa/rtl-tournament-simulation-2026-12-19
Status: read-only reconciliation and static review completed; database bootstrap blocked pending an isolated disposable database.

## 1. Source-control reconciliation

Repository: kaabiyamakalo637-pixel/majesty-united-website

Live GitHub checks:
- QA branch head: 342b3479b7d49b872d6d6dd6d61836eb6657f290
- QA head commit: "Document Batch 67 match event integrity work"
- Main branch head at comparison: 5bbb9b0a4ba00caa197619e7f9d8bc8c172fe93b
- QA branch comparison: 128 commits ahead, 0 behind.
- rtl/index.html on QA: blob 3a81bcf4dd6435bba4008d54bf49b49e8f7de404, 655,926 bytes.
- rtl/index.html on main: blob 17e3ff4ee097513c1dce8b9d12c0f16cbed8d63a, 500,611 bytes.

Handover identifiers b496e5d and 9ad5a96 are abbreviated values and cannot be resolved as a commit/blob using the current repository API. b496e5d returns no commit. The current QA branch head and its full file blob SHA are now recorded as the authoritative live baseline. The historical checkpoint discrepancy is documented as unresolvable from the supplied abbreviated references, not silently treated as an exact match.

No application source was edited in this batch.

## 2. Current Supabase baseline

Target inspected read-only: existing modern rtl-staging project rmftoabjghnhqmueyvos.

- Project status: ACTIVE_HEALTHY.
- Public tables: 34.
- RLS enabled: 34 of 34 public tables.
- Recorded migrations: 3.
- Existing Supabase development branches: none.
- Senior clubs: 2 rows.
- Senior players: 0 rows.
- Senior fixtures: 0 rows.
- Senior match events: 0 rows.
- Senior player appearances: 0 rows.
- New senior match-state, team-sheet, substitution and shootout tables: absent.

No schema, data, grants, policies, functions or deployment settings were changed.

The existing legacy/restored Supabase projects were not used as disposable QA targets. No new paid Supabase project or branch was created.

## 3. Bootstrap compatibility review

Reviewed the committed Batch 32 foundation, Batch 33 transactional RPC draft, Batch 34 integrity corrections, Batch 36 event idempotency patch and Batch 37 substitution-window patch against the live modern staging catalog.

The additive direction is appropriate: it keeps the existing senior fixture, event, player and appearance tables and adds separate match state, team sheets, substitutions and shootout records. The existing senior fixture lifecycle CHECK must remain intact. Match periods belong in the separate match-state model.

The drafts are not yet safe to execute. Static review found the following gates:

### Critical security gates
1. Batch 32 creates SECURITY DEFINER helper functions but does not first revoke default PUBLIC EXECUTE. Granting EXECUTE to authenticated alone does not remove inherited PUBLIC/anon execution.
2. Batch 34 creates SECURITY DEFINER review/resume/transition/substitution functions. Their final grants and PUBLIC/anon revocations need a complete inventory. Do not assume a later grant statement removes default PUBLIC execution.
3. Batch 32 public team-sheet player, substitution and shootout read policies do not include player-level public-profile approval and guardian-consent predicates. Batch 39 contains related privacy policy drafts, but their final definitions and interaction must be reviewed together.
4. New team-sheet parent rows reference a fixture and a club independently. The schema draft does not itself enforce that the selected club is one of that fixture's two participants. Add a constraint or trigger guard and test it.
5. Every SECURITY DEFINER function needs an explicit owner, fixed search_path, scoped EXECUTE grants and JWT-role tests. Static SQL review is not proof of effective permissions.

### Integrity and workflow gates
1. Batch 34 adds a player-to-sheet-club trigger, which addresses cross-club player insertion, but the trigger and parent fixture/club relationship need runtime negative tests.
2. Batch 36 moves event idempotency lookup ahead of phase validation and rejects a reused key with a changed payload. Test duplicate and concurrent requests after full-time.
3. Batch 37 moves substitution retry lookup ahead of phase validation and adds substitution-window tracking. Test identical retries after phase changes and concurrent double-substitution attempts.
4. Shootout design still rejects unequal eligible player counts. The reduction-to-equate rule remains a competition decision and is not implemented.
5. Shootout kicker order is chosen by the official per kick. A fixed nominated sequence is not persisted. Confirm whether RTL requires a pre-agreed order.
6. Substitution defaults and windows must be approved as competition rules. The current draft defaults to five substitutions and three regulation windows, plus one extra-time substitution.
7. Added-time and referee clock adjustment semantics need a defined test contract before browser integration.

## 4. Runtime test evidence

No PostgreSQL migration compilation, schema writes, JWT role tests, browser tests, concurrent request tests or Realtime delivery tests were run in this batch.

GitHub push workflow lookup for the current head returned no workflow runs. This is not a passing CI result.

Supabase linter previously reported seven SECURITY DEFINER views as critical and additional function-grant and policy findings. These remain open until role-based tests and approved remediation are complete.

## 5. Execution safety decision

Do not execute the Batch 32-37 draft sequence against the existing rtl-staging, rtl-staging-restored, rtl-database-recovery or other existing RTL projects. The handover requires a disposable isolated QA database. The current modern staging project has no Supabase development branches. Creating a new Supabase branch or project may incur charges and was not approved.

Therefore:
- Source baseline: VERIFIED at the current QA branch head.
- Read-only database inventory: COMPLETED.
- Static bootstrap review: COMPLETED with blockers recorded.
- Bootstrap migration execution: BLOCKED.
- Database compatibility tests: NOT RUN.
- Role permission tests: NOT RUN.
- Browser integration tests: NOT RUN.
- Production deployment: NOT PERFORMED.

## 6. Next required batch

1. Obtain an approved isolated disposable PostgreSQL/Supabase QA target without changing the existing RTL projects.
2. Prepare a corrected, ordered migration set with explicit grants/revokes and parent fixture/club integrity enforcement.
3. Apply the migration set only to that isolated target.
4. Run schema compilation, rollback, data-preservation, role/JWT, idempotency, substitution, shootout and concurrency tests.
5. Record exact migration versions and test evidence before app integration.

No completed tournament simulation is repeated by this batch.
