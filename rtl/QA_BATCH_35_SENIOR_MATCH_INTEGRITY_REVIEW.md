# RTL Batch 35: Senior Match Integrity Review and QA Gate

Status: Source-level review completed. No database execution. No app integration. No deployment.

## Review performed
Reviewed the committed Batch 32 schema draft, Batch 33 RPC draft, and Batch 34 correction draft together. Verified the current Batch 34 file from GitHub after the toss update.

## Confirmed design coverage
- Toss winner and choice determine the first shootout club. No fixed home-team first kick.
- A toss decision is required before any kick and cannot change after kicks begin.
- Pause records the prior running period. Resume restores that exact period.
- Team-sheet approval marks the starting XI active and substitutes inactive.
- Substitution checks active outgoing and inactive bench incoming players.
- Shootout rejects unequal eligible player counts rather than silently inventing a reduction procedure.
- Shootout records scores separately from regulation goals.
- Shootout includes normal-time early-clinch checks and paired sudden-death resolution.

## Critical defects and unresolved design gates

### 1. Event idempotency remains incomplete
Batch 33 checks fixture status and other request conditions before returning an existing event for a repeated client_event_id. A retry after a match state transition may therefore fail instead of returning the original event. The event RPC needs idempotency lookup immediately after authorisation and fixture lock, before phase validation. It must also compare the retry payload with the stored event to reject reuse of the same key for a different event.

### 2. Shootout kick ordering and reduction
The current design rejects unequal eligible kicker counts. This is an explicit temporary policy, not a complete implementation of the applicable competition rules. The league must approve the reduction-to-equate rule before implementation.
The toss is entered by the authorised official after the physical toss. The system does not generate a random coin toss.

### 3. Shootout repeat order
The current function requires every eligible player to kick once before any player repeats, but it does not store or enforce a manager-approved ordered kicker list. The official chooses each next kicker. Add an ordered list if RTL requires a fixed nominated sequence.

### 4. Substitution rules
The draft prevents any player from appearing in more than one substitution record as outgoing or incoming. This is stricter than some competition rule sets. Confirm the number of permitted substitutions, substitution windows, concussion substitutions and re-entry rules before implementation. The current model also does not enforce a maximum number of substitutions.

### 5. Team-sheet and player identity
Approval validates 11 starters, one captain and one goalkeeper, but the database must also validate the team-sheet player club against the sheet club in a constraint or trigger. A foreign key to player_id alone does not guarantee this relationship. The approval transaction needs this explicit check.

### 6. Clock and period semantics
Elapsed time is cumulative across periods. The UI must derive displayed period time from the stored cumulative seconds and period start boundary. The current draft does not define a complete added-time entry model or referee adjustment workflow. Confirm whether the match clock should stop at the regulation duration or continue to show added time.

### 7. Public privacy
Public lineup output must check player public-profile approval and guardian/consent requirements where applicable. The Batch 32 public team-sheet policy does not yet include these player-level checks. Public event, substitution and shootout details need a field-level privacy review.

### 8. RPC security and database validation
Review SECURITY DEFINER ownership, search_path, EXECUTE grants, direct table privileges, and RLS bypass behaviour in a real isolated database. Static text review does not prove effective permissions. Check every RPC's fixture and club scope under all five staff roles and anon.

## Test gate
Do not mark the senior module complete until all of the following pass in a disposable QA database:
1. Apply Batch 32, Batch 33 and Batch 34 in order.
2. Run schema and function compilation checks.
3. Run role-based RLS tests for Main Admin, RTL Staff, League Organiser, Club Manager, Match Official and anon.
4. Run concurrent duplicate event requests and confirm exactly one event and one score update.
5. Retry the same idempotency key with a different payload and confirm rejection.
6. Run pause/resume through all four running periods and stale-version conflicts.
7. Run valid, invalid, duplicate and concurrent substitutions.
8. Run both toss choices for both toss-winning clubs.
9. Test shootout alternation, repeat eligibility, early clinch, tied regulation shootout, and sudden death.
10. Test public player consent and visibility.
11. Test app integration on mobile and desktop, including live public updates.

## Current status
- GitHub QA artifacts: committed.
- Static review: completed for this batch.
- PostgreSQL parser/compile: pending.
- Runtime SQL tests: pending.
- RLS/security tests: pending.
- App integration tests: pending.
- Supabase changes: none.
- Production deployment: none.

## Next work
Correct the remaining RPC idempotency and validation gaps, then obtain an isolated disposable database before any SQL execution. Do not use either existing RTL Supabase project for this test.
