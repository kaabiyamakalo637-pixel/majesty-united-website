# RTL Batch 37: Explicit Substitution Window Tracking

Status: SQL draft committed. Not executed.

## Change
The earlier substitution RPC inferred windows from period labels. That was insufficient because multiple distinct stoppages can occur in one half.

This batch adds an explicit substitution_window_number to each substitution and requires the organiser client to submit a stable window number for each stoppage. Multiple player changes at the same stoppage share the same number.

The RPC now:
- Locks the fixture and match state.
- Returns an identical retry after a phase change.
- Rejects idempotency-key reuse with a different substitution payload.
- Validates active outgoing and unused substitute incoming.
- Enforces configured team substitution count.
- Counts distinct regulation window numbers rather than halves.
- Separates extra-time substitution allowance.
- Records the window number with the substitution.

## Important limitation
The organiser UI must allocate and reuse the same window number for every substitution made during one stoppage. The current SQL draft does not itself identify physical stoppages. Regulation and extra-time window policy still requires confirmation in RTL competition regulations.

## Verification
GitHub source commit and fetch verification only. No PostgreSQL compilation or runtime tests. No Supabase changes. No app integration or production deployment.
