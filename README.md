# Caldova Ignite demo

Thirteen **legacy** applications, runnable Caldova Auto + Home, and short,
repeatable GitHub Copilot modernization demos. All application source is bundled;
no additional application clones are needed. No modernized application code,
generated assessment reports, real customer data, or credentials are included.

Watch [Accelerating Java .NET and database modernization with agents | BRK410](https://www.youtube.com/watch?v=I4RmpEAA_bE).
Original samples by PC (puicchan):
[Auto](https://github.com/puicchan/Caldova-Auto),
[Home](https://github.com/puicchan/Caldova-Home), and
[orchestration](https://github.com/puicchan/CaldovaInsurance).

The demo uses the public
[central rulebooks](https://github.com/nishanil/caldova-modernize-rulebook).

## Prerequisites

| Purpose | Requirements |
|---|---|
| Clone and CLI demos | Git, GitHub CLI (`gh auth login`), eligible GitHub Copilot subscription and authenticated **official Modernize CLI**; network access to GitHub and package/container registries |
| Windows runtime | Windows x64, PowerShell 7, Visual Studio 2022 or Build Tools with **ASP.NET/web build targets**, MSBuild, IIS Express (install separately if absent), .NET Framework 4.7.1 reference assemblies or NuGet restore support |
| Containers | Docker Desktop with WSL2/Linux engine and Compose v2; virtualization enabled; allow at least 8 GB Docker memory, 4 CPUs and 20 GB free disk (more on first build) |
| Database tooling | `sqlcmd`, Oracle SQL*Plus and `psql` run **inside the supplied containers**; no host DB tools required |
| Build-only apps | .NET SDK for SDK-style net471 samples; JDK 17+ and Maven 3.9+ for supplemental Java tests (Java 8 target retained); Asset Manager net451 reference assemblies restore from NuGet |
| Oracle-to-PostgreSQL app migration | Node.js 22+ on PATH, JDK 17+, Maven 3.9+ and Docker for real JDBC validation; use a disposable committed branch |

Install Modernize from its [official documentation](https://aka.ms/ghcp-modernization-agent);
verify `modernize --help` and `modernize assess --help` before presenting.
Features and model eligibility can change. No custom Modernize binaries or
feature-flag overrides are supplied. Database/AI assessment may consume credits;
the setup scripts do not run it or provision Azure resources.

Review the Oracle XE image's [license requirements](https://github.com/gvenzl/oci-oracle-xe#license)
and Microsoft's [SQL Server container terms](https://hub.docker.com/r/microsoft/mssql-server)
before pulling. SQL Server runs in Developer edition, for development/demo only.
Auto is an IIS Express Windows application; switching Docker to Windows
containers will **not** run this stack.

## Run the legacy demo

Clone the repository, then run from its root in PowerShell 7:

```powershell
git clone https://github.com/nishanil/caldova-ignite-demo.git
Set-Location .\caldova-ignite-demo
.\scripts\New-DemoEnvironment.ps1
.\scripts\Start-CaldovaDemo.ps1 -InitializeFreshDatabases -NoBrowser
Start-Process http://localhost:18090
```

Sign in as the synthetic persona `customer` or `adjuster`, using the locally
generated `CALDOVA_DEMO_PASSWORD` in `.local\environment.json`. Do not copy that
file into chat, recordings, issues or commits. The setup restricts `.local` to
the current Windows user. It holds plaintext local credentials, not a vault.
Do not regenerate passwords while keeping initialized database volumes.

After signing in as `customer`, select a product and search for its seeded policy:

| Product | Policy number |
|---|---|
| Auto | `CA-10004567` |
| Home (enter through Auto's signed handoff) | `CH-20007842` |

Auto: `http://localhost:18090`; Home: `http://localhost:18091` (enter through
Auto's signed handoff). SQL: `127.0.0.1,11434`; Oracle: `localhost:11522/XEPDB1`.
Ports must be free. Dedicated `caldova-ignite-*` containers/volumes do not reuse
the original demo's resources.

See [run, restart, reset and troubleshooting](docs/how-to-run.md).

## Present the demo

Use the [short scenario guide](demos/README.md):

1. [Assess all thirteen apps](demos/assessment/README.md).
2. [Assess databases](demos/databases/README.md), including a local Asset Manager catalog.
3. [Assess and convert Home's Oracle application code to PostgreSQL](demos/pgsql/README.md), then validate real JDBC paths in disposable containers.
4. [Create/load rulebooks, plan, then execute](demos/rulebooks/README.md) in a disposable copy.

`repos.template.json` is generator input with portable relative paths, not a
CLI-ready manifest: the CLI requires absolute repository paths. For assessment, run
`.\scripts\New-AssessmentManifest.ps1` to generate ignored `.local\repos.json`
with **absolute paths derived from your clone**. Comments and path guidance are
in `repos.example.jsonc`; never pass JSONC to the CLI.

## Included applications

| Folder under `apps` | Legacy baseline / role |
|---|---|
| `auto` | ASP.NET MVC 5, .NET Framework 4.7.1, SQL Server 2019; runnable portal |
| `home` | Java 17, Spring Boot 2.7.18, Oracle XE 21c; runnable claims |
| `asset-manager` | ASP.NET MVC, .NET Framework 4.5.1, AssetManager SQL catalog; assessment fixture |
| `premium-billing`, `policy-renewals`, `agent-commissions`, `claims-triage`, `document-dispatch` | Five net471 assessment/build-only applications |
| `risk-scoring`, `fraud-screening`, `repair-network`, `claims-notifications`, `loss-analytics` | Five Java 8-targeted, Spring Boot 2.3.12 assessment/build-only applications |

These are intentionally outdated educational samples, **not production-ready**.
Use synthetic data, loopback access and disposable local volumes only. The
additional ten apps intentionally retain legacy design/dependency issues; do not
deploy them or connect them to real systems.
