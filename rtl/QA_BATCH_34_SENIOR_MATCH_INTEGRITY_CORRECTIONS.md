# RTL Batch 34: Senior Match Integrity Corrections

Status: Drafted and committed to the isolated GitHub QA branch. Not deployed. Not executed against Supabase. Runtime QA remains pending.

## Scope
- Added a persisted paused-period field and a dedicated resume RPC.
- Reworked the match transition RPC to store and clear pause origin.
- Added active-player state to approved team-sheet entries.
- Added a transactional substitution RPC with active/inactive player checks, duplicate request handling, and fixture-level locking.
- Added per-team shootout kick numbers, starting-club persistence, separate shootout scores and winner.
- Added shootout alternation, repeat-kicker restrictions, substituted-off player exclusion, and early-clinch checks.
- Kept regulation score separate from shootout score.

## Important limitations
- The draft requires equal eligible kicker counts. It does not implement the IFAB reduction-to-equate procedure.
- The shootout function has no fixed first team. An authorised match official/organiser records the toss winner and their choice. The database derives and stores the first-kicking club. Kicks are blocked until this is recorded.
- Sudden-death and early-clinch logic needs execution against a disposable QA database. It is not proven by static review.
- The substitution model blocks a player from being substituted more than once. Confirm this matches the competition's adopted substitution rules before deployment.
- The draft assumes approved team-sheet players form the eligible shootout list except players substituted off.
- Batch 32 and 33 contain earlier draft logic. This batch replaces selected functions and adds columns. Apply order and dependency checks are required.

## Verification
- Source files were reviewed against the exact Batch 32 and 33 drafts on the QA branch.
- SQL syntax was not validated by a PostgreSQL parser.
- No SQL was executed.
- No application UI or API integration was changed.
- No Supabase project was modified.
- No production deployment occurred.

## Required test matrix
1. Pause/resume all four running periods, including stale-version rejection.
2. Clock freeze while paused and resume without elapsed-time loss.
3. Team-sheet approval sets exactly the XI active and bench inactive.
4. Valid substitution updates both player states atomically.
5. Reject inactive outgoing player, active incoming player, duplicate retry mismatch, repeated substitution and cross-club player.
6. Test both toss outcomes and both choices. The toss winner can select first or second. Confirm alternation follows the recorded choice and no default team starts.
7. Reject unequal eligible kicker counts.
8. Each eligible player kicks once before any repeat.
9. Substituted-off players cannot take a shootout kick.
10. Early clinch after regulation kicks.
11. Sudden death only resolves after both teams complete the same round.
12. Duplicate client request returns the original record without duplicating score or kick.

## Next gate
Run this draft, Batch 32 and Batch 33 in a disposable database only after an isolated QA database is explicitly available. Then run concurrency, RLS and end-to-end app tests. Until then, these functions are specifications in SQL form, not tested features.
