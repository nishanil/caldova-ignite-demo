# Caldova-AgentCommissions

**NON-PRODUCTION EDUCATIONAL FIXTURE.** Intentionally weak storage/configuration surfaces are for assessment demonstrations only. Never use real agents, policies, payment details, or production infrastructure.

## Business purpose

Calculates booked commission and cancellation reversals, reconciles ledger balances (including agents with recorded-only balances), and prepares payouts after advances, minimum thresholds, and compliance holds. Debit balances and withheld amounts carry into a subsequent batch.

## Framework and dependencies

.NET Framework 4.7.1 SDK-style executable, C# 7.3. NuGet: `Microsoft.NETFramework.ReferenceAssemblies` 1.0.3 (build-only), `log4net` 2.0.8 (intentionally old). Framework registry, `System.Data.SqlClient`, configuration, and cryptography APIs.

## Intended assessment material

| Source | Concrete educational debt |
| --- | --- |
| `LegacyCommissionStore.cs`, `ReadBranchCode` | HKLM registry dependency and machine-provisioned branch configuration. |
| `LegacyCommissionStore.cs`, `CreateAgentLedgerLookup` | Concatenated SQL inputs and SQL Server coupling; constructs a command without connecting. |
| `LegacyCommissionStore.cs`, `CreateSyntheticLedgerFingerprint` | Weak MD5 batch fingerprint, strictly for nonsecret synthetic identifiers, not authentication or passwords. |
| `LegacyCommissionStore.cs`, `PersistPayout` | Agent-derived unchecked paths, mutable local-drive payout state, process-wide logger configuration, culture-dependent payment text. |
| `App.config` | Integrated Windows SQL authentication with encryption disabled; local-only connection placeholder; machine-local file logging. |
| `Caldova-AgentCommissions.csproj` | Old log4net version for dependency inventory/security analysis; legacy framework lifecycle. |

These are plausible assessment categories rather than unrun Modernize results. No assessment or migration is performed here.

## Safe build

From this directory with an existing .NET SDK:

```powershell
dotnet build .\Caldova-AgentCommissions.csproj --configuration Release
```

Restore may contact configured NuGet feeds. Compilation does not configure log4net, read the registry, create payout files, or connect to SQL Server. Build outputs and package caches are ignored within this app.

Optional Windows .NET Framework check:

```powershell
.\bin\Release\net471\Caldova-AgentCommissions.exe --self-test
```

No arguments prints a build-only notice; the self-test option uses only in-memory synthetic ledger/payout fixtures. No adapters, external services, database, filesystem, registry, or logging sinks are invoked. Independent of all other portfolio applications.
