# Run Auto + Oracle Home locally

Use PowerShell 7 on Windows. Complete the root README prerequisites first.
All commands below are from the clone root; no sibling repo paths are needed.

## First start

```powershell
.\scripts\New-DemoEnvironment.ps1
.\scripts\Start-CaldovaDemo.ps1 -InitializeFreshDatabases -NoBrowser
```

This generates random credentials once, starts dedicated SQL Server/Oracle
containers, installs schema/routines/synthetic seed data, runs both database
contracts, builds Java 17 Home in Docker and Auto with VS MSBuild, then starts
IIS Express. SQL/Oracle passwords are never compiled into application source.
First pull/build may take 10-20 minutes. Home remains **Oracle backed**.

The launcher is Windows-local and must remain running for IIS Express.
If your terminal/automation host kills child processes when it exits, run the
launcher from a normal interactive PowerShell window.

## Demo flow

Open `http://localhost:18090/Account/Login`. The synthetic accounts `customer`
and `adjuster` use the locally generated `CALDOVA_DEMO_PASSWORD` from
`.local\environment.json` (view locally; never record or share it).
As customer, select Auto or Home; Home uses a short-lived signed one-use handoff.
Home fixture policy is `CH-20007842`, Auto policy `CA-10004567`.
Submit a synthetic claim with a small PNG/JPEG, sign out, then sign in as
adjuster to view the claim and protected photos. No real people/data.

## Validate

After **fresh initialization**, run:

```powershell
. .\scripts\Use-DemoEnvironment.ps1
.\scripts\Test-HomeJourney.ps1 -HandoffSecret $env:CALDOVA_HANDOFF_SECRET
.\scripts\Test-AutoJourney.ps1
.\scripts\Start-AssetManagerDatabase.ps1
.\scripts\Test-PostgresDdl.ps1
```

Home journey submits a claim and verifies customer search/review/submission,
adjuster queue/details and protected photo retrieval. It expects claim
`HOME-2026-000001`; reset only this dedicated demo before rerunning.
Run Auto journey after Home journey: it verifies both persona logins, actual
Auto-to-Home signed handoffs, Auto submission/photo retrieval and approval.
Database initialization executes Auto and Oracle `validate.sql` and
`test-submit-claim.sql`, then resets synthetic claims.
The [PostgreSQL guide](../demos/pgsql/README.md) separates this optional DDL
contract coverage from Modernize CLI application-code migration and actual
Oracle row migration. DDL tests do not exercise Home's Java JDBC paths.

For the existing Java repository integration test against the same disposable
Oracle fixture (adds a synthetic claim), run before resetting or shutting down:

```powershell
. .\scripts\Use-DemoEnvironment.ps1
$env:HOME_DB_URL = 'jdbc:oracle:thin:@//home-oracle:1521/XEPDB1'
$env:HOME_DB_USERNAME = 'CALDOVA_HOME'
$env:HOME_DB_PASSWORD = $env:HOME_ORACLE_PASSWORD
$env:HOME_INTEGRATION_TESTS = 'true'
$app = (Resolve-Path .\apps\home).Path
docker run --rm --name caldova-ignite-home-tests --network caldova-ignite-demo_default `
  --env HOME_DB_URL --env HOME_DB_USERNAME --env HOME_DB_PASSWORD `
  --env CALDOVA_HANDOFF_SECRET --env HOME_INTEGRATION_TESTS `
  --mount "type=bind,source=$app,target=/workspace" --workdir /workspace `
  maven:3.9-eclipse-temurin-17 mvn --batch-mode --no-transfer-progress `
  '-Dtest=HomeClaimRepositoryIntegrationTest' test
```

Default Home Docker builds run the unit tests and skip that explicitly gated
integration test. Legacy fixture dates/expected claim years are pinned to 2026;
if rehearsing in another year, update only disposable synthetic fixtures and
matching test expectations, not real clocks or production data.

## Restart and stop (preserve data)

```powershell
.\scripts\Stop-CaldovaDemo.ps1
.\scripts\Start-CaldovaDemo.ps1 -NoBrowser
```

Do not add `-InitializeFreshDatabases` on ordinary restarts.
`Stop-CaldovaDemo.ps1 -KeepDatabasesRunning` stops only IIS Express and Home web.
PID ownership checks prevent stopping an unrelated IIS process.
Stop preserves dedicated volumes and generated credentials.

## Explicit fixture reset

This is destructive **only to this demo's Auto/Home fixtures**:

```powershell
.\scripts\Stop-CaldovaDemo.ps1
.\scripts\Start-CaldovaDemo.ps1 -InitializeFreshDatabases -NoBrowser
```

For a complete disposable stack reset, including AssetManager and photos, first
stop it, load its environment, then remove only its named Compose resources:

```powershell
. .\scripts\Use-DemoEnvironment.ps1
docker compose -p caldova-ignite-demo -f .\compose\linux\compose.yml down --volumes
# Keep .local\environment.json and reuse passwords on the next fresh start.
```

Never use Docker prune or delete another project's volumes. Do not regenerate
credentials to troubleshoot an existing initialized volume.

## Resources and troubleshooting

| Service | Dedicated name | Loopback port |
|---|---|---|
| Auto IIS Express | PID recorded in `.local\ignite-demo` | 18090 |
| SQL Server | `caldova-ignite-auto-sql` | 11434 |
| Oracle XE | `caldova-ignite-home-oracle` | 11522 |
| Home web | `caldova-ignite-home-web` | 18091 |
| PostgreSQL contracts | `caldova-ignite-pgsql`, removed after test | none |

Docker must report `linux` for `docker info --format '{{.OSType}}'`. Start
Docker Desktop normally if its engine pipe is missing. SQL Server plus Oracle
are memory-heavy; increase Docker resources if unhealthy. Check status and logs:

```powershell
docker ps --filter name=caldova-ignite
docker logs --tail 60 caldova-ignite-home-oracle
docker logs --tail 60 caldova-ignite-home-web
```

Treat logs as private; do not commit them. For missing WebApplication targets,
install VS ASP.NET/web build tools. For IIS binding failures, ensure 18090 is
free and IIS Express is installed; do not terminate an untracked process.
For SQL auth errors, load the original `.local` environment; a changed password
does not rotate existing SQL Server/Oracle volume credentials. For Oracle handoff
errors, use Auto's link, check system time and ensure both apps inherited the
same generated secret. Direct Home customer/adjuster URLs without a session are
expected to deny access. Run only one clone's dedicated demo at a time.

## Oracle-to-PostgreSQL modernization

The launcher and journeys above deliberately keep Home Oracle-backed. Follow
the [application migration guide](../demos/pgsql/README.md) in a separate,
committed disposable clone, with Node.js 22+, JDK/Maven and Docker. It enables
Full analysis, configures optional schema-only target DDL and tests, then
creates/reviews/executes the offline Java conversion plan. Conversion validation
must exercise real application JDBC paths in task-owned PostgreSQL containers.
The legacy launcher is not a converted PostgreSQL app launcher.

The assessment/configuration preparation and CLI flags have been checked locally;
paid assessment, plan creation and application conversion remain **pending
validation**. No converted Home source or PostgreSQL deployment is shipped here.

## Other applications

The ten supplemental samples are for assessment/build-only. From a .NET app
folder run `dotnet build`; from a Java sample folder run
`mvn --batch-mode --no-transfer-progress verify` with JDK 17+. Do not launch
their main classes or configure live integrations.

Asset Manager is included unchanged at net451 apart from credential-free local
configuration and packaging. Its database fixture is runnable via
`Start-AssetManagerDatabase.ps1`; the website is not part of Auto/Home runtime.
Build the bundled solution (its historical deployment project is excluded) using
VS MSBuild `/t:Restore,Build /p:RestorePackagesConfig=true`. Its SQL project
optionally requires VS SQL Server Data Tools. Administrator credentials, external
OAuth providers, telemetry and cloud deployment remain unconfigured.
