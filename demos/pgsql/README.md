# Oracle -> PostgreSQL: schema, fixtures, contracts

**No modernized application code is included.** The runnable Home app still
uses Oracle XE 21c. This scenario contains approved PostgreSQL **16.15** DDL for
the bundled legacy Oracle source, not a JDBC/application migration.

| Input/output | Location |
|---|---|
| Oracle six-table source schema | `databases\home-oracle\001-schema.sql` |
| Oracle synthetic seed and package | `databases\home-oracle\002-seed.sql`, `003-routines.sql` |
| PostgreSQL objects | `demos\pgsql\ddl\CALDOVA` |
| Transactional install | `ddl\install.sql` |
| Synthetic fixture | `ddl\seed.sql` |
| Schema/fixture/procedure coverage | `ddl\validate.sql`, `validate_seed.sql`, `test_routines.sql` |

Prompt: **Convert this Oracle schema and package to PostgreSQL 16 with executable parity tests.**
Use it in a disposable copy if generating a new conversion; the prepared SQL
here lets attendees demonstrate the contracts without paying for regeneration.

## Execute the coverage

From the clone root after `New-DemoEnvironment.ps1`:

```powershell
.\scripts\Test-PostgresDdl.ps1
```

The script creates a fresh `postgres:16.15` container with generated password,
no published ports and tmpfs data, executes all five SQL scripts with
`ON_ERROR_STOP=1`, and removes only its owned container in `finally`.
It refuses to take over an existing container with that name.
Inside Linux `psql`, installer `\ir` paths use forward slashes intentionally;
all commands run from PowerShell with Windows source paths.

The schema validator checks table/column/type/nullability, keys/checks,
indexes, identity sequences, independent claim-number sequence and three
procedures. The workflow suite covers successful submission, photos/audit,
idempotent retries, viewing/transitions, validation errors, invalid photo
payloads, transaction rollback, atomic failure and non-idempotent uniqueness
collisions; it prints `WORKFLOW_CASES_PASSED`. This is behavioral contract
coverage, **not** a percentage statement, concurrent-load proof or full app test.
`test_routines.sql` rolls rows back but sequence increments are nontransactional;
run it only in a disposable database.

For your own already-authenticated local PostgreSQL connection, equivalent
commands are:

```powershell
Push-Location .\demos\pgsql\ddl
psql -X --set=ON_ERROR_STOP=1 --file=install.sql
psql -X --set=ON_ERROR_STOP=1 --file=seed.sql
psql -X --set=ON_ERROR_STOP=1 --file=validate.sql
psql -X --set=ON_ERROR_STOP=1 --file=validate_seed.sql
# Disposable databases ONLY:
psql -X --set=ON_ERROR_STOP=1 --file=test_routines.sql
Pop-Location
```

Install refuses a nonempty `caldova` schema, and seed conflicts fail without
silently replacing data. Eight `INDEX` extract files document constraint-owned
indexes; do not execute them a second time.

## Important semantic changes

Oracle `VARCHAR2`/CLOB become varchar/text; identity IDs use bigint.
Oracle DATE becomes timestamp without time zone at seconds precision.
Package routines become schema-qualified invoker-security procedures
`caldova.submit_claim`, `record_claim_viewed`, `transition_claim`.
Oracle business errors map to SQLSTATE P2001-P2013/P2020-P2023.
PostgreSQL distinguishes empty strings from NULL: procedure validations
normalize required blank strings, not all direct SQL globally.
JSON arrays are explicitly required (Oracle lax object-wrapping is not retained).
Transactions remain caller-owned; submission retries only handle submission-ID
conflicts, not unrelated uniqueness failures. Callers must adapt Oracle OUT
parameters/package names, JDBC driver and vendor-error handling.

## Actual row migration is separate

Running `seed.sql` creates equivalent **synthetic fixtures**, not exported Oracle
rows. To rehearse real migration, use only a disposable synthetic Oracle source:

1. Stop writers and record source counts, IDs, constraints and sequence state.
2. Export explicit columns locally with an approved Oracle/PostgreSQL migration
   tool; exclude credentials, auth tables and private customer/photo payloads.
   Do not copy `seed.sql` over actual data.
3. Install schema without seed, import rows in FK order: customers, policies,
   properties, claims, photos, audit. Preserve identity IDs using an explicit
   `OVERRIDING SYSTEM VALUE` load where necessary, and preserve timestamps/nulls.
4. Advance every identity/claim-number sequence past imported maxima. Validate
   counts, per-key values/checksums, nulls, constraints, orphan checks and dates
   before enabling writes. Run procedure contracts only in another disposable
   database; sequence changes cannot be rolled back.
5. Adapt and test Java separately, rehearse cutover/rollback with a backup and
   explicit authorization. This distribution deliberately stops before that.

No live row exporter, data migration execution or production parity claim is
included. Never reuse private infrastructure exports or real user photos.
