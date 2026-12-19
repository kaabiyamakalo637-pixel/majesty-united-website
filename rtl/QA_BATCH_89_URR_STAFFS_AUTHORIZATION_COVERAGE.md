# RTL Batch 89: URR STAFFS Authorization Test Coverage Expansion

Date: 2026-12-19
Branch: qa/rtl-tournament-simulation-2026-12-19

## Work completed

Expanded `rtl/qa/rtl_urr_staffs_authorization_test_matrix.sql`.

Commit: `f64b304a7fda873784e26a6ddbcb363f121f9aeb`

The matrix now explicitly covers:
- Active and inactive group membership.
- Group deactivation and immediate scope loss.
- Multiple separately assigned competition scopes.
- Ordinary academy Club Manager and League Organiser isolation.
- Global Main Admin and RTL Staff permissions.
- Trigger execution privilege behaviour.
- Group metadata read policy recursion and RLS composition.
- Non-senior competition rejection.
- Existing senior fixture, event and player relational integrity.
- Optional URR STAFFS table absence without breaking existing roles.
- Fail-closed behaviour for unexpected lookup errors.
- Workspace switching and logout scope clearing.
- Prevention of central youth admin loaders for URR STAFFS.

## Review findings

The migration design remains a draft. The group self-read policy depends on the assignment self-read policy, which must be confirmed under real authenticated JWT execution. The trigger functions have direct EXECUTE revoked from client roles. PostgreSQL trigger invocation behaviour must be verified in the isolated runtime test, not inferred from static review.

The migration has not been applied. No isolated database is available in the current approved workflow. No live staging or production database was modified.

## Status

- Test coverage specification: UPDATED.
- PostgreSQL parser/runtime: NOT TESTED.
- JWT/RLS simulation: NOT TESTED.
- Trigger execution: NOT TESTED.
- App adapter: BLOCKED pending database contract validation.
- Browser/mobile: NOT TESTED.
- Production deployment: NOT APPROVED.

## Next gate

Obtain an approved isolated PostgreSQL environment or an approved temporary test database with no production data. Validate the migration and full authorization matrix there before integrating the senior workspace adapter into the app.
