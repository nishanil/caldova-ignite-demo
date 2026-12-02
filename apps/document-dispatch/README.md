# Caldova-DocumentDispatch

**NON-PRODUCTION EDUCATIONAL FIXTURE.** Intentionally retains insecure SOAP/archive patterns. Never host it, restore untrusted archives, process real policy documents, or connect it to a production system.

## Business purpose

Renders synthetic policy schedule/renewal/cancellation notices, selects digital vs postal channels with cancellation priority and notice lead times, and selects retry work using bounded attempts and exponential backoff. Includes a real WCF service/data contract surface for legacy SOAP readiness analysis. SOAP batches resolve identifiers against notices previously prepared in the same service instance.

## Framework and dependencies

.NET Framework 4.7.1 SDK-style executable, C# 7.3. Framework `System.ServiceModel` WCF, `System.Runtime.Serialization`, and `System.Configuration`. NuGet: `Microsoft.NETFramework.ReferenceAssemblies` 1.0.3 (build-only), `DotNetZip` 1.13.3 (intentionally old).

## Intended assessment material

| Source | Concrete educational debt |
| --- | --- |
| `PolicyDispatchSoapService.cs` | Framework-only WCF SOAP service and single-instance in-process dictionary state; restart loss, unbounded retention, and scale-out limitations. |
| `App.config`, `system.serviceModel` | `basicHttpBinding` with security `None`, large message allowance, and localhost-only plain HTTP placeholder. No host is started. |
| `LegacyDocumentArchive.cs`, `StageDocument`/`ArchiveBatch` | Local-drive archive/outbox, unchecked document/batch-derived paths, whole-directory batch snapshots with no coordinated ownership. |
| `LegacyDocumentArchive.cs`, `RestoreBatch` | Old ZIP extraction dependency and overwrite-on-restore with no application-level entry validation or size limits. Never supply untrusted archives. |
| `Caldova-DocumentDispatch.csproj` | Legacy framework/WCF platform coupling and old archive dependency for readiness and dependency-security inventory. |

These are intended assessment topics, not asserted Modernize detections or fabricated report findings.

## Safe build

From this app directory using an existing .NET SDK:

```powershell
dotnet build .\Caldova-DocumentDispatch.csproj --configuration Release
```

NuGet restore may contact configured feeds. Compilation needs no SOAP server, archive directory, or Windows service provisioning. Outputs and restore caches are ignored within the app.

Optional in-memory checks on the existing Windows .NET Framework runtime:

```powershell
.\bin\Release\net471\Caldova-DocumentDispatch.exe --self-test
```

No arguments prints a build-only notice. Tests call `DispatchService` and directly instantiate the SOAP service with fixed synthetic objects; no `ServiceHost`, archive API, network, filesystem, registry, database, or external system is used. This component remains independent of the other portfolio samples.
