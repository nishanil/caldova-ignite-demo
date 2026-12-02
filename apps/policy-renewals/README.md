# Caldova-PolicyRenewals

**NON-PRODUCTION EDUCATIONAL FIXTURE.** Deliberately retains legacy integration debt; use synthetic inputs only. Do not deploy, register scheduled tasks, or call the external adapters.

## Business purpose

Evaluates renewal eligibility against notice/grace windows, outstanding premium, cancellation, and underwriting review limits. Computes renewal offers, orders expiring policy batches, and exports CSV with stable dates/currency and quoted fields. Includes rejected policies in the notice window so batch reviewers can see why automation stopped.

## Framework and dependencies

.NET Framework 4.7.1 SDK-style executable, C# 7.3. NuGet: `Microsoft.NETFramework.ReferenceAssemblies` 1.0.3 (build-only), `Newtonsoft.Json` 11.0.2 (intentionally old rule-file dependency). Framework configuration, XML, and synchronous networking APIs.

## Intended assessment material

| Source | Concrete educational debt |
| --- | --- |
| `LegacyRenewalBatch.cs`, `LoadRules` | Mutable machine-local JSON rules and old JSON dependency; no centralized configuration/versioning. |
| `LegacyRenewalBatch.cs`, `WriteNightlyExport` | Fixed local outbox, local wall-clock filenames, overwrite-prone daily output, and no multi-instance coordination. |
| `LegacyRenewalBatch.cs`, `RequestLegacyRate` | Synchronous `HttpWebRequest`, unencrypted HTTP, long blocking timeout, no retry/cancellation; endpoint is `example.invalid`. |
| `LegacyRenewalBatch.cs`, `CreateWindowsTaskDefinition` | Windows Task Scheduler schema, absolute executable location, Windows time-zone identifier, local-time schedule assumptions. Only generates XML; never registers a task. |
| `App.config` | Environment-specific paths and old appSettings-based configuration. |
| `RenewalService.cs`, `ExportBatch` | CSV quoting is implemented, but spreadsheet formula normalization is deliberately absent at the export boundary; use synthetic identifiers only. |

Potential readiness/dependency/security categories only; no Modernize assessment, findings, or scores are claimed.

## Safe build

From this app directory, use an existing .NET SDK:

```powershell
dotnet build .\Caldova-PolicyRenewals.csproj --configuration Release
```

NuGet restore may use the configured feed. Build never executes the adapters and requires no scheduler, rating service, or rule file. Scoped ignore rules exclude build/restore outputs.

Optional Windows .NET Framework in-memory verification:

```powershell
.\bin\Release\net471\Caldova-PolicyRenewals.exe --self-test
```

Default execution prints a build-only notice. Self-tests do not use the filesystem, network, database, EventLog, registry, or scheduler. This application is independent of the other portfolio apps.
