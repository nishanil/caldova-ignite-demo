# Caldova-PremiumBilling

**NON-PRODUCTION EDUCATIONAL FIXTURE.** Contains deliberately insecure legacy integration surfaces. Use synthetic input only. Do not deploy it or connect the adapters to real billing systems.

## Business purpose

Independent premium invoicing and collections batch component: splits annual premiums with a final-installment rounding adjustment, applies credits and grace-period/capped overdue charges, and prepares ordered collections while honoring holds and rejecting duplicate policies. It does not integrate with Auto, Home, or any other sample.

## Framework and dependencies

.NET Framework 4.7.1, SDK-style executable, C# 7.3. NuGet: `Microsoft.NETFramework.ReferenceAssemblies` 1.0.3 (build-only reference assemblies), `Newtonsoft.Json` 10.0.3 (intentionally old). Uses framework `System.Configuration`, `System.Data.SqlClient`, and Windows EventLog.

## Intended assessment material

| Source | Concrete educational debt |
| --- | --- |
| `LegacyBillingAdapters.cs`, `CreateOverdueLookup` | Non-parameterized SQL lookup and direct SQL Server coupling. Command construction does not open a connection. |
| `LegacyBillingAdapters.cs`, `ReadLegacyInvoice` | Polymorphic JSON deserialization with `TypeNameHandling.Auto` and no type allow-list; only suitable as a negative fixture. |
| `LegacyBillingAdapters.cs`, `ArchiveInvoice` | Local-drive state and unchecked policy-derived file paths; multi-instance/cloud storage and input-boundary concerns. |
| `LegacyBillingAdapters.cs`, `RecordBatch` | Windows EventLog source provisioning and machine-local operations assumptions. |
| `App.config` | Machine configuration, integrated Windows SQL authentication, and disabled database transport encryption. Localhost placeholder only, no credentials. |
| `Caldova-PremiumBilling.csproj` | Legacy framework lifecycle and old JSON dependency, useful for dependency/security inventory. |

These are candidate assessment categories, not findings or scores from an assessment. No Modernize assessment was run.

## Safe build

From this app directory using an existing .NET SDK:

```powershell
dotnet build .\Caldova-PremiumBilling.csproj --configuration Release
```

Restore may contact the configured NuGet feed; build does not execute application logic or touch integration systems. Reference assemblies allow compilation without installing another host framework/toolchain. Outputs and restore caches are scoped to ignored `bin`/`obj` directories.

Optional on Windows with the existing .NET Framework runtime:

```powershell
.\bin\Release\net471\Caldova-PremiumBilling.exe --self-test
```

No arguments prints a build-only notice. The only execution option runs fixed in-memory fixtures; no database, filesystem, network, registry, or EventLog calls. Legacy adapters are intentionally not wired into the entry point.
