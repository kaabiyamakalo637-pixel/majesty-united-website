# RTL Batch 29: Tournament QA Harness Runbook

## Purpose
This package prepares deterministic synthetic checks for the tournament engine. It does not modify RTL source or either existing Supabase database.

## Files
- `rtl/qa/rtl_tournament_simulation_harness.sql`: temporary-table test harness.
- `rtl/QA_BATCH_29_TOURNAMENT_QA_RUNBOOK.md`: this runbook.

## Safety
- The SQL uses temporary tables only and ends with ROLLBACK.
- It does not call production RTL RPCs or write to public RTL tables.
- Do not run it against either existing RTL database as a substitute for an isolated QA environment.
- Before runtime execution, review the script and run it in a disposable QA database/session.
- The current Supabase project has no development branches. No branch or new project has been created.

## Test scenarios and expected counts
| Scenario | Expected |
|---|---:|
| 10-team single round-robin | 45 fixtures |
| 10-team double round-robin | 90 fixtures |
| 12 teams, three groups of four | 18 fixtures |
| 9 teams, uneven groups 4/3/2 | 10 fixtures |
| 16 group labels | A through P |
| Points calculation | 3 points per win in the seeded check |
| Duplicate fixture | Unique-key rejection |

## Important limitation
This harness validates deterministic pairing counts, group isolation, home/away reversal, basic points calculation and a duplicate-key model. It does not prove the existing RTL database RPCs, RLS policies, fixture publication workflow, qualification, playoff progression or app UI. Those require a disposable QA database with the actual RTL schema and role identities.

## Next integration tests
1. Port fixture-generation assertions to the actual fixture-generation implementation after it exists.
2. Verify group standings partition by competition, age-category link and group.
3. Verify configurable points-for-win and the agreed tie-break policy.
4. Verify qualification uniqueness and bracket source references.
5. Verify shootout winner resolution before finalization.
6. Verify promotion, playoff and relegation settings.
7. Run anonymous, Club Manager, League Organiser, RTL Staff and Main Admin access tests.
8. Capture mobile organiser and public-page evidence.
