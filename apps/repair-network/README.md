# Caldova-RepairNetwork

**BUILD-ONLY EDUCATIONAL SAMPLE. NOT FOR PRODUCTION.** Retains intentional legacy/cloud/security concerns for assessment. Never deploy, connect a real vendor database, supply credentials or import real vendor records. Tests use synthetic vendor IDs and abstract area codes. No Modernize steps or reports are included.

## Business operations

Imports a complete vendor roster from CSV, validates and atomically replaces its in-memory roster, selects approved vendors by locality/trade ordered by hourly rate, and calculates labor/material/tax estimates. A separate JDBC operation checks contract expiry using SQL Server's `dbo` schema and `GETDATE()`.

## Stack and potential assessment categories

- Java **11** source/API/bytecode, Spring Boot **2.5.15**, MVC on the `javax.servlet` stack; built with Microsoft JDK **25.0.5**. Java 11 is the historical runtime baseline, not a tested deployment target.
- Explicit **Commons CSV 1.8**, **Commons IO 2.6**, and **Microsoft SQL Server JDBC 8.4.1.jre11** plus obsolete Boot-managed web dependencies provide a distinct older dependency graph.
- `importLocalDrop` reads a configured local-drive CSV in full using Commons IO, and imports have no batch-size limit. File-drop ingestion and a process-local roster impede durable, multi-replica operation.
- `LegacyVendorRepository` correctly binds the vendor parameter, but retains per-call connections, SQL Server-specific SQL and a configured JDBC URL with **`encrypt=false`**. No database is created or contacted by builds/tests.
- The estimate endpoint setting assumes plaintext HTTP at `example.invalid`; it is configuration only, not an active integration.
- Controllers deliberately lack authentication/authorization, including the roster replacement operation. Input validation does not remedy access-control debt.

These describe review opportunities, not guaranteed scanner detections.

## Safe independent build

From this app folder in PowerShell:

```powershell
# Set JAVA_HOME to your installed JDK 17+ directory.
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
mvn --batch-mode --no-transfer-progress clean verify
```

Modern compiler/Surefire plugins accommodate the host JDK without changing the legacy application. The ordinary JAR in `target` is build-only, not an executable Boot bundle. Tests parse strings in memory and exercise matching, estimates and failed-import preservation; no Spring startup, real file drops, JDBC or network. Maven may restore dependencies. Do not start the main class or add this project to the recording runtime.
