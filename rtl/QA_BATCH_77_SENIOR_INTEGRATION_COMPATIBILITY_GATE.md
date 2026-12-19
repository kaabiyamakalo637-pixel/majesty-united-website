# RTL Batch 77: Senior Module Integration Compatibility Gate

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19
Scope: Selective recovery of the historical URRFA senior module into the current RTL application.

## Verified source baseline
- Current QA app: rtl/index.html, 8,078 lines, 655,926 bytes, blob SHA 3a81bcf4dd6435bba4008d54bf49b49e8f7de404.
- Historical source: commit a8da8873a9790145e0070e666fdb7ae2d7eba7e3, 6,278 lines, blob SHA 17e3ff4ee097513c1dce8b9d12c0f16cbed8d63a.
- Current QA app initializes Supabase JS with schema rtl_app and uses the Supabase client directly.
- Historical senior module uses a separate PostgREST helper (rtlRequest), legacy URL/key constants (RTL_DATA_URL, RTL_DATA_KEY), sessionStorage token/role authentication, and older manager role names.
- Current app uses Supabase Auth sessions and rtl_staff_assignments. Its access model is not compatible with the historical rtlRequireManager() gate without an explicit adapter and role mapping.
- Current app has no URRFA senior public page, manager login, dashboard, or senior runtime functions.

## Integration gate findings
1. Blindly copying the old senior module would create a mixed authentication model. It would not inherit the current RTL staff session safely.
2. The historical senior module reads and writes legacy senior table names, including rtl_senior_match_lineups. The currently inventoried database includes rtl_senior_clubs, rtl_senior_fixtures, rtl_senior_match_events, rtl_senior_player_match_appearances and related views, but does not include rtl_senior_match_lineups or the new match operations tables drafted in December.
3. The historical lineup save handler deletes existing rows before inserting replacements. This is non-atomic and risks losing a saved lineup if the insert fails. It must not be restored unchanged.
4. The current source uses a different data access layer and staff workspace model. A safe integration requires a compatibility layer built on the current Supabase client, an explicit senior-role authorization policy, and a transactional lineup save operation.
5. No SQL was executed. No Supabase project or production data was changed. No Cloudflare deployment was made.

## Batch 77 result
- Historical module and integration dependencies inspected: VERIFIED.
- Current application and historical module compatibility: BLOCKED pending auth/data adapter and schema alignment.
- Senior UI/JS integration: NOT IMPLEMENTED.
- Browser, database, mobile, tournament simulation QA: NOT RUN.
- Production deployment: NOT APPROVED.

## Next implementation batch
- Map existing senior tables and current organisation/staff assignments to one canonical senior manager authorization model.
- Replace legacy fetch/sessionStorage helpers with the current Supabase client and authenticated session.
- Rebuild lineup persistence around a server-side transactional RPC. Do not use delete-then-insert from the browser.
- Reconcile all senior operations with the actual existing schema before adding migrations.
- Integrate public and manager UI only after those contracts are fixed, then run syntax, role, database, desktop/mobile and full tournament simulation tests.
