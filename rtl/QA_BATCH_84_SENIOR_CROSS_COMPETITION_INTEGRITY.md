# RTL QA Batch 84: Senior Cross-Competition Integrity Review

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19

## Finding
Read-only inspection of the existing senior schema found that foreign keys enforce row existence but do not enforce competition/team consistency:
- A fixture's home and away club foreign keys could point to clubs in different competitions.
- A match event's club/player references were not constrained to the fixture's participating teams.
- A player appearance's club/player references were not constrained to the fixture's participating teams.

These are data-integrity risks independent of RLS. A user with valid access to one competition should not be able to create cross-competition references.

## Draft hardening added
Updated the review-only URR STAFFS migration with private trigger guards:
1. Fixture guard: both home and away clubs must belong to the fixture competition.
2. Match event guard: event club must be a fixture participant; event player must belong to event club; related player must belong to a participating club.
3. Player appearance guard: appearance club must be a fixture participant and player must belong to that club.

All trigger functions are SECURITY DEFINER in rtl_private, use an empty search_path, fully qualify table references, and have EXECUTE revoked from PUBLIC, anon and authenticated. Trigger runtime privilege semantics still require PostgreSQL validation.

Updated migration commit:
ccfeeec6932e397f81b8f12b0c00ea00012c983a

Expanded authorization matrix commit:
07f7f3c920e1d89ba0c964b6c864a28c8e55e152

## Static source checks
Re-fetched migration after edits. Checks:
- private authorization helper present.
- senior competition type guard present.
- fixture club guard present.
- event player/club guard present.
- appearance guard present.
- no old public helper reference.
- 4 trigger declarations and 9 policy declarations present.
- 10 function dollar delimiter markers, balanced pairs.

These are source checks only. No PostgreSQL parser or runtime execution has occurred.

## Status
- Existing schema constraint review: complete.
- Cross-competition integrity risks identified: complete.
- Trigger guard drafts: complete.
- Authorization matrix: expanded.
- PostgreSQL execution: pending.
- JWT/RLS and trigger tests: pending.
- UI integration: pending.
- Existing staging and production: unchanged.

## Next
Review competition/team ownership rules and policy OR-composition, then build the current-auth integration patch only after a safe isolated PostgreSQL environment is available. Do not apply this draft to existing staging.
