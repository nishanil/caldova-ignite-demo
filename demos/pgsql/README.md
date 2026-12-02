# Migrate Home's Oracle application code to PostgreSQL

Follow the [official Modernize CLI workflow](https://learn.microsoft.com/en-us/azure/developer/github-copilot-app-modernization/modernization-agent/migrate-oracle-to-postgresql):
**Full analysis -> review a conversion plan -> execute -> validate real
application database access in disposable PostgreSQL containers.**

**No modernized application code is included.** Home starts as Java 17 /
Spring Boot 2.7.18 with active Oracle JDBC and package calls. Conversion happens
only in your disposable clone, not in this published legacy baseline.
This workflow does not migrate database servers or customer rows, deploy Azure
resources, or establish production readiness. An Oracle server is not required
for this source-based assessment.

## Prerequisites and disposable baseline

Use the authenticated official Modernize CLI, **Node.js 22+ on PATH**, JDK 17+,
Maven 3.9+, and a running Docker engine for isolated PostgreSQL validation.
Node is required by the migration helpers even though the CLI bundles its own
runtime; no npm runtime packages are required. Assessment/planning/execution
can consume AI credits.

Keep the running Auto/Home demo unchanged. In a separate PowerShell window,
clone into an unused directory and create an attached branch:

```powershell
git clone https://github.com/nishanil/caldova-ignite-demo.git .\caldova-oracle-postgres-demo
Set-Location .\caldova-oracle-postgres-demo
git switch -c demo-oracle-postgres
$homeApp = (Resolve-Path .\apps\home).Path
```

Run the following sections from that disposable clone root. Use a current CLI
release supporting the linked preview; check `modernize assess --help`,
`modernize plan create --help` and `modernize plan execute --help`.

## 1. Prepare optional target DDL and explicit test configuration

The prepared PostgreSQL **16.15** per-object files describe target contracts;
they are not converted Java code. Copy only those schema objects into Home's
application boundary and install its repository configuration:

```powershell
$postgresDdl = Join-Path $homeApp 'database\postgres'
$modernizeConfig = Join-Path $homeApp '.github\modernize'
New-Item -ItemType Directory -Force -Path $postgresDdl, $modernizeConfig | Out-Null
Copy-Item .\demos\pgsql\ddl\CALDOVA\* -Destination $postgresDdl -Recurse
Copy-Item .\demos\pgsql\oracle-postgres.example.json `
  -Destination (Join-Path $modernizeConfig 'oracle-postgres.json')
git add -- .\apps\home\database\postgres .\apps\home\.github\modernize\oracle-postgres.json
git commit -m "Prepare offline Oracle-to-PostgreSQL conversion inputs"
```

The supplied example becomes `apps\home\.github\modernize\oracle-postgres.json`:

```json
{
  "postgres-ddl-folder": "database\\postgres",
  "options": ["tests"]
}
```

Paths resolve from the application root, `apps\home`, not the shell directory.
`tests` explicitly enables baseline support, test generation and broken-test
repair. If configuration already exists, merge these settings instead of
overwriting it. A committed, clean application baseline on an attached branch
is required before conversion.

DDL is optional: code-only assessment/conversion can omit the DDL setting.
An explicitly configured missing, empty or invalid folder is an error.
Only schema-only UTF-8 exports belong in a DDL folder: no fixtures, credentials,
SQL-client includes or filesystem links. Do not point the setting at all of
`demos\pgsql\ddl`, which also contains installer, seed and test scripts.
Original Oracle definitions can optionally use a separate `oracle-ddl-folder`
and exact `oracle-schema`; the bundled runtime/reset scripts are not such a
dedicated export. DDL settings are not `modernize assess` command-line flags.

## 2. Assess with Full analysis

The supplied `assessment-config.yaml` sets `analysisCoverage: full`.
Default **Issue only** coverage does not run the additional Oracle application
assessment. In the interactive UI, select **General / Analysis Coverage ->
Full analysis**, then **Assess locally**. Headless equivalent:

```powershell
$assessmentConfig = (Resolve-Path .\demos\pgsql\assessment-config.yaml).Path
modernize assess `
  --source $homeApp `
  --assess-config $assessmentConfig `
  --output-path .\reports\home-oracle-postgres `
  --format markdown `
  --delegate local `
  --no-tty `
  --prompt "Assess Oracle-to-PostgreSQL application-code migration readiness."
```

If you already maintain an assessment YAML file, merge `analysisCoverage: full`
into it and pass that path instead. The prompt describes scope; it does not
enable Full analysis or configure DDL/test options.

Open the application report printed by the CLI and follow **Oracle to PostgreSQL
App Readiness**. Its external report is under that repository report's
`externals\oracle-to-postgresql-app-assessment`. Review scope limitations and
DDL errors before continuing. Assessment is bounded, read-only static analysis:
it does not build, test, run Docker, connect to databases or convert source.

## 3. Create and review the conversion plan

Paste the actual **application assessment `index.md`** path printed by the
assessment, including any repository/versioned directories; do not guess it
from the output root or substitute the external readiness report.

```powershell
$assessmentReport = (Resolve-Path -LiteralPath (Read-Host 'Application report index.md path')).Path
$request = @'
Migrate Home's Oracle application code to PostgreSQL using the offline Java adapter.
Validate real JDBC paths in task-owned PostgreSQL Docker containers with synthetic data and cleanup.
Preserve authentication and frameworks; do not access customer databases or deploy resources.
'@
modernize plan create $request `
  --source $homeApp `
  --language java `
  --plan-name oracle-postgres `
  --assess-file-path $assessmentReport `
  --delegate local `
  --no-tty
```

Review the generated plan/tasks before executing. The conversion task must use
**`migration-oracle-to-postgresql-app-java`**, not the different Java workflow
`migration-oracle-to-postgresql`. Confirm Home-only changes, preservation of
public behavior/authentication, and baseline/build/test/packaging/cleanup gates.
Allow task-owned local PostgreSQL Docker validation: a mock-only restriction
cannot establish real JDBC compatibility.

## 4. Execute and inspect application validation

Only after approving the plan:

```powershell
modernize plan execute `
  --source $homeApp `
  --language java `
  --plan-name oracle-postgres `
  --delegate local `
  --no-tty
```

The CLI manages task ordering, branches and commits. Review driver/configuration,
SQL, sequence/package routine calls, error handling, tests and packaging changes.
The existing launcher still configures **Oracle**; it is not a launcher for the
converted app. Use the reviewed plan's isolated application validation, not the
legacy Auto/Home startup script, as evidence of PostgreSQL compatibility.

Inspect `conversion-report.md` and `conversion-state.json` under the plan's task
work folder. Require real application JDBC/ORM-path assertions against
task-owned PostgreSQL containers, synthetic data and fixture cleanup.
Missing Docker/dependent validation remains incomplete.

| Outcome | Meaning |
|---|---|
| `RUNTIME_VALIDATION_NEEDED` | Strongest offline outcome, even after isolated Docker tests pass; controlled customer-target validation remains |
| `PARTIAL` | Required behavior is deferred, or required validation failed/could not run |

Neither outcome means production `READY`. Validate deployment-specific schema,
privileges, authentication, representative workloads and operations separately.
Do not commit converted source back to this legacy-only demo repository.
