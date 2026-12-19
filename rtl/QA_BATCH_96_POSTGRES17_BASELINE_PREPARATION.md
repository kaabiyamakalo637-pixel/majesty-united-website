# RTL Batch 96: Reproducible PostgreSQL 17 Baseline Preparation

Date: 2026-12-19
Branch: `qa/rtl-tournament-simulation-2026-12-19`

## Objective

Determine whether the senior match migration drafts can be executed against a faithful, disposable PostgreSQL 17 copy of the current RTL schema without creating another paid Supabase project or changing staging.

## Checks completed

### Repository baseline

- Checked the QA branch for `supabase/config.toml` and tracked `supabase/migrations`.
- No Supabase CLI project configuration or full baseline migration directory was found in the repository.
- The staging migration history still contains only three migrations:
  - `20261217140849_extend_ppr_qualification_and_scheduling`
  - `20261217141122_add_optional_ppr_zone_switches`
  - `20261217224122_rtl_competition_results`

These three migrations do not recreate the live database.

### Local runtime capability

Checked the available execution environment for:
- Docker
- Supabase CLI
- PostgreSQL client (`psql`)
- `pg_dump`
- Podman
- Python PostgreSQL parsers/drivers (`pglast`, `sqlglot`, `psycopg`, `psycopg2`)

None are installed in the current execution environment. A PostgreSQL 17 parser or disposable server is therefore not available here.

### Supabase-supported baseline route

Current Supabase documentation describes two relevant CLI paths:

1. `supabase db dump --linked --schema public,rtl_app --file rtl-schema.sql`
   - Reads schema definitions from the linked remote database.
   - Does not need to export live application rows for a schema-only baseline.
   - Requires Supabase CLI, project linking and database credentials.

2. `supabase db pull`
   - Generates a migration baseline from the remote schema.
   - Requires a Docker-compatible local runtime for schema diffing.
   - Can update remote migration history when recording the baseline. It is not selected for this no-write audit.

The preferred route is a reviewed schema-only dump. Do not export production data, auth users, secrets, access tokens, or private personal information. Do not commit database credentials or connection strings.

## Required baseline contents

The local test baseline must preserve the existing schema dependencies used by RTL, including:
- public application tables, enums, constraints, indexes, views, functions, triggers and RLS policies
- rtl_app objects used by the current app data layer
- auth references required to resolve foreign keys and policies, without exporting auth user data
- relevant grants and roles, handled safely without copying production credentials

A partial dump of only the five senior tables is insufficient because senior authorisation and integrity depend on existing RTL organisations, competitions, staff assignments, helper functions and policies.

## Current result

- Live schema inventory: COMPLETED, read-only.
- Full baseline export: BLOCKED by missing CLI/runtime and no authorised local database credential path in this execution environment.
- PostgreSQL 17 restore: NOT STARTED.
- Draft migration execution: NOT TESTED.
- Staging: UNCHANGED.
- Production: UNCHANGED.
- Additional paid Supabase branch: NOT CREATED.

## Next action required to unblock

A schema-only dump must be obtained through an authorised local Supabase CLI session, then added to the QA workspace after review and secret removal. The local test runtime must be PostgreSQL 17.12 or compatible PostgreSQL 17.

Once that baseline is available, continue with:
1. Restore into disposable local PostgreSQL 17.
2. Apply the five draft migrations in dependency order.
3. Run the senior runtime QA harness.
4. Run the URR STAFFS authorization matrix under representative JWT roles.
5. Record actual pass/fail output and fix failures before app integration.

Do not apply these drafts to staging as a substitute for a disposable test database.
