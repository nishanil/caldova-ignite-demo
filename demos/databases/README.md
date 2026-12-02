# Assess the databases, not just application code

Run Auto/Home fresh initialization first. The SQL source fixture is
`databases\auto-sqlserver`; Oracle source is `databases\home-oracle`.
Home's legacy driver/package usage remains Oracle-specific.

## Asset Manager SQL fixture

```powershell
.\scripts\Start-AssetManagerDatabase.ps1
```

This starts only this demo's SQL service if needed and installs the bundled
legacy migration/seed into **AssetManager** only when that catalog is absent.
It checks **13 tables, 5 categories, 18 products and 20 stores**. It does not
seed users, passwords or live business records. Reruns validate without resetting.
The same instance holds Auto in a separate **CaldovaAuto** catalog.

Two ignored, current-user-inherited ACL configuration files are generated:
`.local\assessment-AssetManager.json` and `.local\assessment-CaldovaAuto.json`.
Each uses `action: Assess` and one `sqlConnectionStrings` entry scoped to its
catalog on `127.0.0.1,11434`; authentication is generated locally. Source Asset
Manager configuration names that endpoint/catalog but contains no SQL password.
Auto's live connection is environment-only; do not infer another app's database
from sibling folders.

## Opt-in assessment

Verify `modernize assess --help` and the installed tool's database assessment
prerequisites. Native SQL tools/extensions, SQL permissions and supported targets
may vary by CLI release; connectivity alone does not establish support.
The local fixture uses demo-only SQL `sa` for setup/assessment, never production.
For real databases use least-privilege assessment accounts and official guidance.

```powershell
$config = (Resolve-Path .\.local\assessment-AssetManager.json).Path
modernize assess --source .\apps\asset-manager --output-path .\reports\asset-db --delegate local --no-tty --prompt "Assess AssetManager SQL readiness using authMode=ConfigFile and configFilePath=$config only for 127.0.0.1,11434/AssetManager; do not display credentials, collect performance data or change resources."
```

For Auto substitute its source folder, output folder, config path and catalog
**together**. Never reuse AssetManager's scoped auth for Auto or Oracle.
Inspect the native SQL report for actual instance/catalog identity, completion
status and errors before showing recommendations. Configuration-based sizing
is a recommendation, not measured production capacity; performance collection
requires explicit approval. Missing/failed native reports mean DB assessment
is incomplete, not that the database passed.

## Oracle application and conversion prerequisites

Oracle XE must be healthy on `localhost:11522/XEPDB1`; generated auth stays in
`.local\environment.json`. SQL*Plus inside the Oracle container runs source
schema/routine validation during initialization. Application assessment:

```powershell
modernize assess --source .\apps\home --output-path .\reports\home --delegate local --no-tty --prompt "Assess the Oracle dependencies and PostgreSQL migration blockers."
```

Do not claim this is the SQL Server native assessment or that PostgreSQL DDL
means the Java application has migrated. For a live Oracle assessment/export,
use a supported Oracle account and official tools locally, review scope and
permissions, and keep auth/exports ignored. Do not invent a SQL auth JSON schema
for Oracle or pass SQL Server's config to it.
See [PostgreSQL DDL, row migration and coverage](../pgsql/README.md).
