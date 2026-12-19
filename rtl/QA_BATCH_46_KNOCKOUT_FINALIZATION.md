# RTL Batch 46: Knockout Finalization and Shootout Results

Status: Database design draft committed. No schema changes executed.

## Confirmed live staging gap
The current `rtl_fixtures` table stores regulation/extra-time aggregate scores and match period, but it has no dedicated shootout score or shootout winner columns. The existing `rtl_finalize_competition(uuid)` function:
- selects semi-finals, final and third-place match by exact `round_label` text;
- requires each match to be `full_time` and decisive on home_score/away_score;
- derives winners from home_score/away_score only;
- therefore rejects a level score decided by penalties and cannot record a penalty winner;
- does not verify the complete bracket fixture set, duplicate final/semifinal rows, or a configured third-place policy.

## Batch 46 draft
`rtl/qa/migrations/20261219_knockout_shootout_result_foundation_draft.sql` proposes:
- dedicated home/away shootout scores;
- explicit shootout winner team ID;
- checks that scores are nonnegative, decisive, match the winner and only accompany a full-time level match;
- a BEFORE trigger to reject inconsistent shootout results.

The draft ends with ROLLBACK and has not been executed. It is not yet connected to `rtl_finalize_competition`. The next database implementation must update finalization to prefer the explicit shootout winner when regulation/extra-time scores are level, and preserve the actual match score separately from shootout tally.

## Important unresolved decisions
1. Should a third-place match be mandatory or optional per competition format?
2. Are semi-final and final round labels controlled enum values or organiser-entered labels? Current function relies on exact text.
3. Does the public competition result display regulation/extra-time score and shootout score separately? Recommended: yes.
4. Should bracket fixture generation automatically create semi-finals, final and optional third-place match from group qualification? This needs a defined qualification rule and must not infer it from arbitrary standings.

## QA status
- Schema and function definitions inspected read-only.
- No database migration executed.
- No finalization RPC executed.
- No browser integration test.
- No production deployment.
