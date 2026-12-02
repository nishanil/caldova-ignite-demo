# Caldova-ClaimsTriage

**NON-PRODUCTION EDUCATIONAL FIXTURE.** The Web API and XML adapters intentionally contain unsafe legacy patterns. Do not host this component, submit untrusted XML, use real claim data, or connect it to a production system.

## Business purpose

Inbound claims triage: scores loss exposure, injury, late reporting and referral flags; routes special investigation, coverage review, injury, or product queues; calculates review deadlines; orders inbound batches; summarizes overdue/urgent queue workloads.

## Framework and dependencies

.NET Framework 4.7.1, SDK-style build-only executable containing a genuine ASP.NET Web API 2 `ApiController` and attribute routes. C# 7.3. NuGet: `Microsoft.NETFramework.ReferenceAssemblies` 1.0.3 (build-only), `Microsoft.AspNet.WebApi.Core` 5.2.3, `Newtonsoft.Json` 10.0.3 (also used by Web API formatters). Framework XML and configuration APIs.

The console entry point is a safe verification harness, **not** a web host. No IIS installation, `Global.asax`, listener, database, or runtime deployment is needed to compile. The API component is intentionally unhosted.

## Intended assessment material

| Source | Concrete educational debt |
| --- | --- |
| `ClaimsController.cs` | Legacy Web API 2 controller dependency and endpoints without authorization; they must never be exposed. |
| `ClaimsController.cs`, `WebApiConfig.Register` | Error-detail policy always exposes implementation details if someone adds a host. |
| `LegacyClaimIntake.cs`, `Parse` | DTD processing and external XML resolution deliberately enabled; untrusted XML could access external resources. Never exercised by self-tests. |
| `LegacyClaimIntake.cs`, `ReadMachineDrop` | Local Windows drop folder and unchecked file-name composition. Not invoked by the API or entry point. |
| `App.config` | Absolute local-drive paths and localhost-only plain HTTP placeholder. |
| `Caldova-ClaimsTriage.csproj` | Old Web API/JSON dependencies and legacy framework lifecycle for dependency/security inventory. |

Only intended analysis categories are described; no Modernize findings or scores have been generated.

## Safe build

From this app directory using an existing .NET SDK:

```powershell
dotnet build .\Caldova-ClaimsTriage.csproj --configuration Release
```

NuGet restore may contact configured feeds. Compilation starts no server and accesses no claim-drop files or integration systems. Scoped ignore rules exclude build/restore output.

Optional with the existing Windows .NET Framework runtime:

```powershell
.\bin\Release\net471\Caldova-ClaimsTriage.exe --self-test
```

Tests instantiate only the business service with fixed synthetic objects, not controllers, an HTTP configuration, or the unsafe XML reader. No network, filesystem, registry, database, or external service access. Independent of the other apps.
